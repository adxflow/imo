#include "nat_wx.h"
#include <wx/wx.h>
#include <wx/settings.h>
#include <wx/choice.h>
#include <wx/notebook.h>
#include <wx/listctrl.h>
#include <wx/menu.h>
#include <wx/filedlg.h>
#include <wx/dirdlg.h>
#include <wx/msgdlg.h>
#ifdef NAT_WX_GTK3
#include <wx/nativewin.h>
#include <gtk/gtk.h>
#endif
#include <algorithm>
#include <vector>
#include <map>
#include <string>
#include <limits>
#include <memory>
#include <cstdio>
#include <exception>
#include <thread>
#include <cstdlib>

namespace {
class NatApp : public wxApp {
public:
    bool OnInit() override { SetExitOnFrameDelete(false); return true; }
};
// Stable widget kind codes, shared with the Ada Native_Kind mapping.
enum Widget_Kind : int {
    Kind_Application = 0,
    Kind_Window = 1,
    Kind_Panel = 2,
    Kind_Button = 3,
    Kind_Label = 4,
    Kind_Text_Entry = 5,
    Kind_Checkbox = 6,
    Kind_Selector = 7,
    Kind_Table = 8,
    Kind_Menu_Bar = 9,
    Kind_Menu = 10,
    Kind_Menu_Item = 11,
    Kind_Dialog = 12,
    Kind_Tab_Bar = 13,
    Kind_Tab = 14
};
struct Node { Widget_Kind kind; wxWindow* window; long long event; nat_click click; int spacing; wxSizer* content; int mode; std::string plain_text; bool updating; bool selection_pending; long long activation;
    wxMenuBar* bar; wxMenu* menu; wxMenuItem* item; int parent; wxSizer* actions;
    wxSize minimum;
    bool background_set;
    bool left_aligned;
#ifdef NAT_WX_GTK3
    GtkWidget* embedded_menu;
    GtkWidget* embedded_item;
#endif
};
std::map<int, Node> nodes;
int last = 0;
bool running = false;
wxDialog* active_modal = nullptr;
int active_custom = 0;
unsigned long long modal_generation = 0;
int argc = 1;
char app_name[] = "nat";
char* argv[] = {app_name, nullptr};
// The native runtime belongs to the process, not to an Ada session.
bool runtime_ready = false;
std::thread::id runtime_owner;
void shutdown_runtime() noexcept {
    if (!runtime_ready) return;
    try {
        wxTheApp->DeletePendingEvents();
        wxTheApp->ProcessIdle();
        wxTheApp->OnExit();
        wxEntryCleanup();
    } catch (...) {
        std::fprintf(stderr, "NAT wx runtime cleanup failed\n");
    }
    runtime_ready = false;
}
bool ensure_runtime() {
    if (runtime_ready) return runtime_owner == std::this_thread::get_id();
    if (wxTheApp) return false;
    if (!wxEntryStart(argc, argv)) return false;
    try {
        if (!wxTheApp->CallOnInit()) { wxEntryCleanup(); return false; }
    } catch (...) { wxEntryCleanup(); throw; }
    runtime_ready = true;
    runtime_owner = std::this_thread::get_id();
    if (std::atexit(shutdown_runtime) != 0) {
        shutdown_runtime();
        return false;
    }
    return true;
}
bool loop_active() { return running || active_modal; }

// Determine the dialog incarnation at signal receipt, before CallAfter.
int event_dialog(long long event) {
    for (const auto& pair : nodes) {
        if (pair.second.event != event && pair.second.activation != event) continue;
        auto it = nodes.find(pair.first);
        while (it != nodes.end()) {
            if (it->second.kind == Kind_Dialog) return it->first;
            it = nodes.find(it->second.parent);
        }
        break;
    }
    return 0;
}
void deliver_event(long long event, nat_click click, unsigned long long generation) {
    if (!loop_active() || (generation && (!active_custom || generation != modal_generation ||
                                           !active_modal->IsModal()))) return;
    if (click && !click(event)) {
        if (active_modal && active_modal->IsModal()) active_modal->EndModal(wxID_CANCEL);
        else if (running) wxTheApp->ExitMainLoop();
    }
}
void post_event(long long event, nat_click click) {
    if (!loop_active() || !event) return;
    const int owner = event_dialog(event);
    if (owner && owner != active_custom) return;
    const auto generation = owner ? modal_generation : 0;
    wxTheApp->CallAfter([event, click, generation]() {
        deliver_event(event, click, generation);
    });
}
#ifdef NAT_WX_GTK3
// The embedded menu uses GTK menu items, but queues the same NAT event IDs
// as the frame-owned wxMenuBar. Never dispatch Ada inside GTK's signal stack.
void embedded_menu_activate(GtkMenuItem*, gpointer data) {
    try {
        auto it = nodes.find(GPOINTER_TO_INT(data));
        if (it != nodes.end() && it->second.kind == Kind_Menu_Item)
            post_event(it->second.activation, it->second.click);
    } catch (...) {
        std::fprintf(stderr, "NAT wxGTK menu activation failed\n");
    }
}
struct Gtk_Unref {
    void operator()(GtkWidget* widget) const noexcept { g_object_unref(widget); }
};
using Gtk_Widget_Ref = std::unique_ptr<GtkWidget, Gtk_Unref>;
Gtk_Widget_Ref own_widget(GtkWidget* widget) {
    return Gtk_Widget_Ref(widget ? GTK_WIDGET(g_object_ref_sink(widget)) : nullptr);
}
void refresh_geometry(Node& node);
#endif
struct Modal_Scope {
    explicit Modal_Scope(wxDialog* dialog, int custom = 0) {
        active_modal = dialog;
        active_custom = custom;
        ++modal_generation;
    }
    ~Modal_Scope() { active_custom = 0; active_modal = nullptr; }
    Modal_Scope(const Modal_Scope&) = delete;
    Modal_Scope& operator=(const Modal_Scope&) = delete;
};
// On wxGTK the native best-size cache can still describe the previous text
// or font. Measure the actual label using its current font before sizing it.
void update_text_minimum(wxWindow* w, const wxSize& requested = wxSize(0, 0)) {
    w->InvalidateBestSize();
    auto label = dynamic_cast<wxStaticText*>(w);
    if (!label && !dynamic_cast<wxButton*>(w)) return;

    w->SetMinSize(wxDefaultSize);
    w->InvalidateBestSize();
    wxSize minimum = w->GetBestSize();
    if (label) {
        const wxString text = label->GetLabelText();
        const wxFont font = label->GetFont();
        int width = 0, height = 0;
        size_t start = 0;
        do {
            const size_t end = text.find('\n', start);
            const wxString line = text.Mid(start, end == wxString::npos
                ? wxString::npos : end - start);
            int line_width = 0, line_height = 0;
            label->GetTextExtent(line, &line_width, &line_height, nullptr, nullptr, &font);
            width = std::max(width, line_width);
            height += std::max(line_height, label->GetCharHeight());
            if (end == wxString::npos) break;
            start = end + 1;
        } while (true);
        minimum.x = std::max(minimum.x, width);
        minimum.y = std::max(minimum.y, height);
    }
    minimum.x = std::max(minimum.x, requested.x);
    minimum.y = std::max(minimum.y, requested.y);
    w->SetMinSize(minimum);
}

void stop_if_hidden() {
    if (!running) return;
    for (const auto& pair : nodes)
        if (pair.second.kind == Kind_Window && pair.second.window &&
            pair.second.window->IsShown()) return;
    wxTheApp->ExitMainLoop();
}
}
wxIMPLEMENT_APP_NO_MAIN(NatApp);

extern "C" int nat_wx_create(int kind_id, int parent, const char* text,
                             int width, int height, long long event, long long activate_event,
                             nat_click click, int expand) {
    const auto kind = static_cast<Widget_Kind>(kind_id);
    try {
        if (last == std::numeric_limits<int>::max()) return 0;
        const int id = ++last;
        if (kind == Kind_Application) {
            if (!nodes.empty() || !ensure_runtime()) return 0;
            nodes.emplace(id, Node{kind, nullptr, 0, nullptr, 4, nullptr, 0, {}, false, false, 0, nullptr, nullptr, nullptr, 0});
            return id;
        }
        auto p = nodes.find(parent);
        if (p == nodes.end()) return 0;
        const wxString label = wxString::FromUTF8(text);
        // The default menu bar remains owned by the native frame.
        // On wxGTK3 an appended menu bar participates in the normal layout.
        if (kind == Kind_Menu_Bar && p->second.kind == Kind_Window) {
            auto frame = static_cast<wxFrame*>(p->second.window);
            if (frame->GetMenuBar()) return 0;
            for (const auto& pair : nodes)
                if (pair.second.kind == Kind_Menu_Bar && pair.second.parent == parent) return 0;
#ifdef NAT_WX_GTK3
            if (!expand) {
                auto widget = own_widget(gtk_menu_bar_new());
                if (!widget) return 0;
                std::unique_ptr<wxNativeWindow> wrapper(new wxNativeWindow);
                if (!wrapper->Create(frame, wxID_ANY, widget.get())) return 0;
                // Create holds its own GTK reference; transfer our reference as
                // documented for wxNativeWindow instead of reparenting a frame menu.
                wrapper->Disown();
                widget.release();
                nodes.emplace(id, Node{kind, wrapper.get(), 0, nullptr, 0, nullptr, 0, {},
                                       false, false, 0, nullptr, nullptr, nullptr, parent});
                try {
                    if (!p->second.content->Add(wrapper.get(), 0, wxEXPAND)) {
                        nodes.erase(id); return 0;
                    }
                    wrapper->Show();
                    refresh_geometry(nodes.at(id));
                } catch (...) {
                    p->second.content->Detach(wrapper.get());
                    nodes.erase(id);
                    throw;
                }
                wrapper.release();
                return id;
            }
#endif
            std::unique_ptr<wxMenuBar> bar(new wxMenuBar);
            nodes.emplace(id, Node{kind, nullptr, 0, nullptr, 0, nullptr, 0, {},
                                   false, false, 0, bar.get(), nullptr, nullptr, parent});
            try { frame->SetMenuBar(bar.get()); }
            catch (...) { nodes.erase(id); throw; }
            bar.release();
            return id;
        }
        if (kind == Kind_Menu && p->second.kind == Kind_Menu_Bar) {
#ifdef NAT_WX_GTK3
            if (p->second.window) {
                auto item = own_widget(gtk_menu_item_new_with_label(text));
                auto submenu = own_widget(gtk_menu_new());
                if (!item || !submenu) return 0;
                gtk_menu_item_set_submenu(GTK_MENU_ITEM(item.get()), submenu.get());
                Node node{kind, nullptr, 0, nullptr, 0, nullptr, 0, {},
                          false, false, 0, nullptr, nullptr, nullptr, parent};
                node.embedded_item = item.get();
                node.embedded_menu = submenu.get();
                nodes.emplace(id, node);
                gtk_menu_shell_append(GTK_MENU_SHELL(p->second.window->GetHandle()), item.get());
                gtk_widget_show(item.get());
                try { refresh_geometry(p->second); }
                catch (...) {
                    nodes.erase(id);
                    gtk_widget_destroy(item.get());
                    throw;
                }
                // The node owns the item; the item owns its submenu.
                item.release();
                return id;
            }
#endif
            std::unique_ptr<wxMenu> menu(new wxMenu);
            // One handler per menu, including items appended later. Capture the
            // core identity before deferring, never resolve a queued native ID.
            menu->Bind(wxEVT_MENU, [id](wxCommandEvent& e) {
                for (const auto& pair : nodes) {
                    const auto& n = pair.second;
                    if (n.kind != Kind_Menu_Item || n.parent != id || n.item->GetId() != e.GetId()) continue;
                    post_event(n.activation, n.click);
                    return;
                }
                e.Skip();
            });
            nodes.emplace(id, Node{kind, nullptr, 0, nullptr, 0, nullptr, 0, {},
                                   false, false, 0, nullptr, menu.get(), nullptr, parent});
            try {
                if (!p->second.bar->Append(menu.get(), label)) {
                    nodes.erase(id); return 0;
                }
            } catch (...) { nodes.erase(id); throw; }
            menu.release();
            return id;
        }
        if (kind == Kind_Menu_Item && p->second.kind == Kind_Menu) {
#ifdef NAT_WX_GTK3
            if (p->second.embedded_menu) {
                auto item = own_widget(gtk_menu_item_new_with_label(text));
                if (!item) return 0;
                if (!g_signal_connect(item.get(), "activate",
                        G_CALLBACK(embedded_menu_activate), GINT_TO_POINTER(id))) return 0;
                Node node{kind, nullptr, event, click, 0, nullptr, 0, {},
                          false, false, activate_event, nullptr, nullptr, nullptr, parent};
                node.embedded_item = item.get();
                nodes.emplace(id, node);
                gtk_menu_shell_append(GTK_MENU_SHELL(p->second.embedded_menu), item.get());
                gtk_widget_show(item.get());
                item.release();
                return id;
            }
#endif
            std::unique_ptr<wxMenuItem> item(new wxMenuItem(p->second.menu, wxID_ANY, label));
            nodes.emplace(id, Node{kind, nullptr, event, click, 0, nullptr, 0, {},
                                   false, false, activate_event, nullptr, nullptr, item.get(), parent});
            try {
                if (!p->second.menu->Append(item.get())) {
                    nodes.erase(id); return 0;
                }
            } catch (...) { nodes.erase(id); throw; }
            item.release();
            return id;
        }
        std::unique_ptr<wxWindow> w;
        if (kind == Kind_Dialog && p->second.kind == Kind_Window) {
            auto dialog = new wxDialog(p->second.window, wxID_ANY, label, wxDefaultPosition,
                wxSize(width, height), wxDEFAULT_DIALOG_STYLE | wxRESIZE_BORDER);
            w.reset(dialog);
            auto root = new wxBoxSizer(wxVERTICAL);
            dialog->SetSizer(root);
            auto content = new wxBoxSizer(wxVERTICAL);
            root->Add(content, 1, wxEXPAND | wxALL, 8);
            auto actions = new wxBoxSizer(wxHORIZONTAL);
            actions->AddStretchSpacer();
            root->Add(actions, 0, wxEXPAND | wxLEFT | wxRIGHT | wxBOTTOM, 8);
            dialog->Bind(wxEVT_CLOSE_WINDOW, [dialog](wxCloseEvent&) {
                if (dialog->IsModal()) dialog->EndModal(wxID_CANCEL);
                else dialog->Hide();
            });
            nodes.emplace(id, Node{kind, dialog, 0, nullptr, 4, content, 0, {},
                                   false, false, 0, nullptr, nullptr, nullptr, parent, actions});
            w.release();
            return id;
        }
        const bool container = p->second.kind == Kind_Window || p->second.kind == Kind_Panel ||
            p->second.kind == Kind_Dialog || p->second.kind == Kind_Tab;
        if (kind == Kind_Window && p->second.kind == Kind_Application) {
            auto frame = new wxFrame(nullptr, wxID_ANY, label, wxDefaultPosition,
                                     wxSize(width, height));
            w.reset(frame);
            frame->SetSizer(new wxBoxSizer(wxVERTICAL));
            frame->Bind(wxEVT_CLOSE_WINDOW, [frame](wxCloseEvent& e) {
                if (e.CanVeto()) e.Veto();
                frame->Hide();
                stop_if_hidden();
            });
        } else if (kind == Kind_Panel && container) {
            w.reset(new wxPanel(p->second.window));
            w->SetSizer(new wxBoxSizer(wxVERTICAL));
        } else if (kind == Kind_Tab_Bar && container) {
            auto book = new wxNotebook(p->second.window, wxID_ANY);
            w.reset(book);
            book->Bind(wxEVT_NOTEBOOK_PAGE_CHANGED, [id, event, click, book](wxBookCtrlEvent& e) {
                if (e.GetEventObject() != book) { e.Skip(); return; }
                auto it = nodes.find(id);
                if (it != nodes.end() && !it->second.updating) post_event(event, click);
                e.Skip();
            });
        } else if (kind == Kind_Tab && p->second.kind == Kind_Tab_Bar) {
            auto book = static_cast<wxNotebook*>(p->second.window);
            w.reset(new wxPanel(book, wxID_ANY));
            w->SetSizer(new wxBoxSizer(wxVERTICAL));
        } else if (kind == Kind_Button && container) {
            auto button = new wxButton(p->second.window, wxID_ANY, label);
            w.reset(button);
            button->Bind(wxEVT_BUTTON, [event, click](wxCommandEvent&) {
                // Dispatch outside the native button's event stack.
                post_event(event, click);
            });
        } else if (kind == Kind_Label && container) {
            wxString literal = label;
            literal.Replace("&", "&&");
            auto control = new wxStaticText(p->second.window, wxID_ANY, literal);
            w.reset(control);
            update_text_minimum(control);
        } else if (kind == Kind_Text_Entry && container) {
            auto entry = new wxTextCtrl(p->second.window, wxID_ANY, label);
            w.reset(entry);
            entry->Bind(wxEVT_TEXT, [event, click](wxCommandEvent&) {
                post_event(event, click);
            });
        } else if (kind == Kind_Checkbox && container) {
            wxString checkbox_label = label;
            checkbox_label.Replace("&", "&&");
            auto control = new wxCheckBox(p->second.window, wxID_ANY, checkbox_label);
            w.reset(control);
            control->SetValue(width != 0);
            control->Bind(wxEVT_CHECKBOX, [event, click](wxCommandEvent&) {
                post_event(event, click);
            });
        } else if (kind == Kind_Selector && container) {
            auto control = new wxChoice(p->second.window, wxID_ANY);
            w.reset(control);
            control->Bind(wxEVT_CHOICE, [event, click](wxCommandEvent&) {
                post_event(event, click);
            });
        } else if (kind == Kind_Table && container) {
            auto control = new wxListCtrl(p->second.window, wxID_ANY, wxDefaultPosition,
                                          wxSize(240, 150), wxLC_REPORT | wxLC_SINGLE_SEL);
            w.reset(control);
            control->SetMinSize(wxSize(240, 150));
            auto changed = [id, event, click](wxListEvent&) {
                auto it = nodes.find(id);
                if (!loop_active() || it == nodes.end() || it->second.updating ||
                    it->second.selection_pending) return;
                const int owner = event_dialog(event);
                if (owner && owner != active_custom) return;
                const auto generation = owner ? modal_generation : 0;
                it->second.selection_pending = true;
                wxTheApp->CallAfter([id, event, click, generation]() {
                    auto current = nodes.find(id);
                    if (current == nodes.end() || current->second.event != event) return;
                    if (generation && (!active_custom || generation != modal_generation)) return;
                    current->second.selection_pending = false;
                    deliver_event(event, click, generation);
                });
            };
            // A change of selected row may generate both deselect and select.
            control->Bind(wxEVT_LIST_ITEM_SELECTED, changed);
            control->Bind(wxEVT_LIST_ITEM_DESELECTED, changed);
            control->Bind(wxEVT_LIST_ITEM_ACTIVATED, [activate_event, click](wxListEvent&) {
                post_event(activate_event, click);
            });
        } else return 0;
        nodes.emplace(id, Node{kind, w.get(), event, click, 4, w->GetSizer(), 0, kind == Kind_Label ? std::string(text) : std::string(), false, false, activate_event, nullptr, nullptr, nullptr, parent});
        try {
            if (kind == Kind_Tab) {
                auto book = static_cast<wxNotebook*>(p->second.window);
                p->second.updating = true;
                bool added;
                try { added = book->AddPage(w.get(), label, book->GetPageCount() == 0); }
                catch (...) { p->second.updating = false; throw; }
                p->second.updating = false;
                if (!added) { nodes.erase(id); return 0; }
            } else if (kind != Kind_Window) {
                const auto& parent_node = p->second;
                const int flags = kind != Kind_Panel && kind != Kind_Table && kind != Kind_Tab_Bar && parent_node.mode == 1
                    ? static_cast<int>(wxALIGN_TOP) : static_cast<int>(wxEXPAND);
                const int border = parent_node.mode == 1 ? wxRIGHT : wxBOTTOM;
                parent_node.content->Add(w.get(),
                    ((kind == Kind_Panel && expand != 0) || kind == Kind_Table || kind == Kind_Tab_Bar) && parent_node.mode != 2 ? 1 : 0,
                    flags | border, parent_node.spacing);
            }
        } catch (...) { nodes.erase(id); throw; }
        w.release();
        return id;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_destroy(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end()) return 0;
        if (it->second.kind == Kind_Application) {
            if (running || nodes.size() != 1) return 0;
            wxTheApp->DeletePendingEvents();
            // Flush deferred destruction, but keep the process runtime alive.
            wxTheApp->ProcessIdle();
            wxTheApp->DeletePendingEvents();
            nodes.erase(it);
        } else if (it->second.kind >= Kind_Menu_Bar && it->second.kind <= Kind_Menu_Item) {
            // Core has already destroyed all addressable descendants.
            auto& n = it->second;
            auto p = nodes.find(n.parent);
            if (p == nodes.end()) return 0;
#ifdef NAT_WX_GTK3
            if (n.embedded_item) {
                const bool top_menu = n.kind == Kind_Menu;
                gtk_widget_destroy(n.embedded_item);
                g_object_unref(n.embedded_item);
                nodes.erase(it);
                // Geometry refresh must not turn a completed destruction into a failure.
                if (top_menu) {
                    try { refresh_geometry(p->second); }
                    catch (...) { std::fprintf(stderr, "NAT wxGTK menu relayout failed\n"); }
                }
                return 1;
            }
            if (n.kind == Kind_Menu_Bar && n.window) {
                if (!p->second.content->Detach(n.window)) return 0;
                delete n.window;
                nodes.erase(it);
                p->second.window->InvalidateBestSize();
                return 1;
            }
#endif
            if (n.kind == Kind_Menu_Item) {
                if (!p->second.menu->Destroy(n.item)) return 0;
            } else if (n.kind == Kind_Menu) {
                auto bar = p->second.bar;
                size_t index = 0;
                while (index < bar->GetMenuCount() && bar->GetMenu(index) != n.menu) ++index;
                if (index == bar->GetMenuCount()) return 0;
                // Remove transfers ownership back to the caller.
                if (bar->Remove(index) != n.menu) return 0;
                delete n.menu;
            } else {
                auto frame = static_cast<wxFrame*>(p->second.window);
                if (frame->GetMenuBar() != n.bar) return 0;
                frame->SetMenuBar(nullptr);
                delete n.bar;
            }
            nodes.erase(it);
        } else {
            auto w = it->second.window;
            if (it->second.kind == Kind_Tab) {
                auto p = nodes.find(it->second.parent);
                if (p == nodes.end()) return 0;
                auto book = static_cast<wxNotebook*>(p->second.window);
                const int index = book->FindPage(w);
                if (index == wxNOT_FOUND) return 0;
                p->second.updating = true;
                bool removed;
                try { removed = book->RemovePage(index); }
                catch (...) { p->second.updating = false; throw; }
                p->second.updating = false;
                if (!removed) return 0;
            }
            // Core destroys descendants first. Detach from the parent's sizer.
            if (it->second.kind != Kind_Dialog)
              if (auto parent = w->GetParent())
                for (const auto& pair : nodes)
                    if (pair.second.window == parent && pair.second.content)
                        pair.second.content->Detach(w);
            w->Hide();
            // Top-level windows must use wxWidgets deferred destruction.
            if (it->second.kind == Kind_Window) {
                if (!w->Destroy()) return 0;
            } else {
                delete w;
            }
            nodes.erase(it);
            stop_if_hidden();
        }
        return 1;
    } catch (const std::exception& e) {
        std::fprintf(stderr, "NAT wx destroy %d: %s\n", handle, e.what());
        return 0;
    } catch (...) {
        std::fprintf(stderr, "NAT wx destroy %d: unknown exception\n", handle);
        return 0;
    }
}
extern "C" int nat_wx_show(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || !it->second.window) return 0;
        if (it->second.kind == Kind_Window) {
            auto window = it->second.window;
            const wxSize minimum = window->GetSizer()->GetMinSize();
            // Respect the current frame size instead of fitting it down
            // to the initial contents (e.g. a short status label).
            // Empty sizers must not produce zero-size GTK resize requests.
            if (minimum.x > 0 && minimum.y > 0) {
                const wxSize current = window->GetClientSize();
                window->SetMinClientSize(minimum);
                if (current.x < minimum.x || current.y < minimum.y)
                    window->SetClientSize(wxSize(
                        current.x < minimum.x ? minimum.x : current.x,
                        current.y < minimum.y ? minimum.y : current.y));
            }
        }
        it->second.window->Show();
        it->second.window->Layout();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_run(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Application || running) return 0;
        bool visible = false;
        for (const auto& pair : nodes)
            if (pair.second.kind == Kind_Window && pair.second.window->IsShown()) visible = true;
        if (!visible) return 1;
        // OnRun may enable exit-on-last-frame by default; use MainLoop
        // directly so only NAT controls the end of each session loop.
        wxTheApp->SetExitOnFrameDelete(false);
        running = true;
        wxTheApp->MainLoop();
        running = false;
        return 1;
    } catch (...) { running = false; return 0; }
}

static int queue_test(int count, bool activation, bool buttons_only = false) {
    try {
        if (running || count <= 0 || !wxTheApp) return 0;
        const Node* button = nullptr;
        for (const auto& pair : nodes) {
            const Widget_Kind kind = pair.second.kind;
            if (kind != Kind_Button && (buttons_only || (kind != Kind_Selector && kind != Kind_Table && kind != Kind_Menu_Item))) continue;
            if (button) return 0;
            button = &pair.second;
        }
        if (!button) return 0;
        const auto event = activation ? button->activation : button->event;
        if (!event) return 0;
        const auto click = button->click;
        // The test can deliberately queue a click before ShowModal begins.
        const auto generation = event_dialog(event) ? modal_generation + 1 : 0;
        for (int i = 0; i < count; ++i)
            wxTheApp->CallAfter([event, click, generation]() {
                deliver_event(event, click, generation);
            });
        return 1;
    } catch (...) { return 0; }
}

extern "C" int nat_test_queue(int count) {
    return queue_test(count, false);
}
extern "C" int nat_test_queue_activation(int count) {
    return queue_test(count, true);
}
// Test-only: select the sole NAT button even when a form has other controls.
extern "C" int nat_test_queue_button(int count) {
    return queue_test(count, false, true);
}

extern "C" int nat_wx_message_dialog(int parent, const char* title, const char* text,
                                      int kind, int confirm) {
    try {
        auto p = nodes.find(parent);
        if (p == nodes.end() || p->second.kind != Kind_Window || active_modal || kind < 0 || kind > 2) return -1;
        const long icon = kind == 0 ? wxICON_INFORMATION : (kind == 1 ? wxICON_WARNING : wxICON_ERROR);
        const long style = confirm ? wxYES_NO | wxNO_DEFAULT | wxICON_QUESTION : wxOK | icon;
        wxMessageDialog dialog(p->second.window, wxString::FromUTF8(text), wxString::FromUTF8(title), style);
        Modal_Scope scope(&dialog);
        const int result = dialog.ShowModal();
        return result == wxID_OK || result == wxID_YES ? 0 : 1;
    } catch (...) { return -1; }
}

extern "C" const char* nat_wx_file_dialog(int parent, const char* title, const char* name, int mode) {
    try {
        auto p = nodes.find(parent);
        if (p == nodes.end() || p->second.kind != Kind_Window || active_modal || mode < 0 || mode > 2) return nullptr;
        static std::string path;
        wxString value;
        path.clear();
        if (mode == 2) {
            wxDirDialog dialog(p->second.window, wxString::FromUTF8(title), wxEmptyString, wxDD_DIR_MUST_EXIST);
            Modal_Scope scope(&dialog);
            if (dialog.ShowModal() != wxID_OK) return path.c_str();
            value = dialog.GetPath();
        } else {
            const long style = mode == 0 ? wxFD_OPEN | wxFD_FILE_MUST_EXIST : wxFD_SAVE | wxFD_OVERWRITE_PROMPT;
            wxFileDialog dialog(p->second.window, wxString::FromUTF8(title), wxEmptyString,
                                wxString::FromUTF8(name), wxFileSelectorDefaultWildcardStr, style);
            Modal_Scope scope(&dialog);
            if (dialog.ShowModal() != wxID_OK) return path.c_str();
            value = dialog.GetPath();
        }
        const auto utf8 = value.ToUTF8();
        if (!utf8.data() || !*utf8.data()) return nullptr;
        path = utf8.data();
        return path.c_str();
    } catch (...) { return nullptr; }
}

extern "C" int nat_wx_dialog_add_button(int handle, const char* text, int result) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Dialog || active_custom == handle ||
            (result != 0 && result != 1)) return 0;
        auto dialog = static_cast<wxDialog*>(it->second.window);
        std::unique_ptr<wxButton> button(new wxButton(dialog, wxID_ANY, wxString::FromUTF8(text)));
        button->Bind(wxEVT_BUTTON, [dialog, result](wxCommandEvent&) {
            if (dialog->IsModal()) dialog->EndModal(result == 0 ? wxID_OK : wxID_CANCEL);
        });
        if (result == 0) {
            button->SetDefault();
            dialog->SetAffirmativeId(button->GetId());
        } else dialog->SetEscapeId(button->GetId());
        it->second.actions->Add(button.get(), 0, wxLEFT, 8);
        button.release();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_show_modal(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Dialog || active_modal) return -1;
        auto dialog = static_cast<wxDialog*>(it->second.window);
        Modal_Scope scope(dialog, handle);
        dialog->Layout();
        const int result = dialog->ShowModal();
        // Clear coalescing flags from the ended modal incarnation.
        for (auto& pair : nodes)
            if (pair.second.kind == Kind_Table && event_dialog(pair.second.event) == handle)
                pair.second.selection_pending = false;
        return result == wxID_OK ? 0 : 1;
    } catch (...) { return -1; }
}
extern "C" int nat_wx_end_modal(int handle, int result) {
    try {
        if (active_custom != handle || !active_modal || !active_modal->IsModal() ||
            (result != 0 && result != 1)) return 0;
        active_modal->EndModal(result == 0 ? wxID_OK : wxID_CANCEL);
        return 1;
    } catch (...) { return 0; }
}

extern "C" int nat_wx_menu_add_separator(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Menu) return 0;
#ifdef NAT_WX_GTK3
        if (it->second.embedded_menu) {
            auto separator = gtk_separator_menu_item_new();
            if (!separator) return 0;
            gtk_menu_shell_append(GTK_MENU_SHELL(it->second.embedded_menu), separator);
            gtk_widget_show(separator);
            return 1;
        }
#endif
        return it->second.menu->AppendSeparator() ? 1 : 0;
    } catch (...) { return 0; }
}

extern "C" int nat_wx_layout(int handle, int mode, int padding, int spacing, int columns) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || (it->second.kind != Kind_Panel && it->second.kind != Kind_Tab) || columns <= 0 ||
            mode < 0 || mode > 2 || padding < 0 || spacing < 0) return 0;
        auto w = it->second.window;
        if (it->second.content->GetItemCount() != 0) return 0;
        std::unique_ptr<wxSizer> inner;
        if (mode == 2) {
            std::unique_ptr<wxFlexGridSizer> grid(new wxFlexGridSizer(columns, spacing, spacing));
            for (int col = 0; col < columns; ++col) grid->AddGrowableCol(col, 1);
            inner = std::move(grid);
        }
        else inner.reset(new wxBoxSizer(mode == 0 ? wxVERTICAL : wxHORIZONTAL));
        std::unique_ptr<wxBoxSizer> outer(new wxBoxSizer(wxVERTICAL));
        auto content = inner.get();
        outer->Add(content, 1, wxEXPAND | wxALL, padding);
        outer->SetMinSize(it->second.minimum);
        inner.release();
        w->SetSizer(outer.release());
        it->second.content = content;
        it->second.spacing = mode == 2 ? 0 : spacing;
        it->second.mode = mode;
        return 1;
    } catch (...) { return 0; }
}

namespace {
wxWindow* style_window(int handle) {
    auto it = nodes.find(handle);
    return it == nodes.end() ? nullptr : it->second.window;
}
bool valid_rgb(int red, int green, int blue) {
    return red >= 0 && red <= 255 && green >= 0 && green <= 255 && blue >= 0 && blue <= 255;
}
void refresh_geometry(Node& node) {
    auto w = node.window;
    // Keep alignment when the selected button's font weight changes.
    if (node.left_aligned) {
#ifdef NAT_WX_GTK3
        auto widget = w->GetHandle() ? GTK_WIDGET(w->GetHandle()) : nullptr;
        while (widget && !GTK_IS_LABEL(widget) && GTK_IS_BIN(widget)) {
            widget = gtk_bin_get_child(GTK_BIN(widget));
            if (widget) gtk_widget_set_halign(widget, GTK_ALIGN_FILL);
        }
        if (widget && GTK_IS_LABEL(widget)) {
            gtk_widget_set_halign(widget, GTK_ALIGN_FILL);
            gtk_label_set_xalign(GTK_LABEL(widget), 0.0f);
        }
#else
        if (node.kind == Kind_Button && !(w->GetWindowStyleFlag() & wxBU_LEFT))
            w->SetWindowStyleFlag((w->GetWindowStyleFlag() & ~wxBU_RIGHT) | wxBU_LEFT);
#endif
    }
    update_text_minimum(w, node.minimum);
#ifdef NAT_WX_GTK3
    if (node.kind == Kind_Menu_Bar && w) {
        GtkRequisition natural;
        gtk_widget_get_preferred_size(GTK_WIDGET(w->GetHandle()), nullptr, &natural);
        w->SetMinSize(wxSize(std::max(node.minimum.x, natural.width),
                             std::max(node.minimum.y, natural.height)));
    }
#endif
    // Invalidate all ancestors before laying out from the outside in.
    // Otherwise an inner sizer can be laid out using its old allocation.
    std::vector<wxWindow*> parents;
    for (auto parent = w->GetParent(); parent; parent = parent->GetParent()) {
        parent->InvalidateBestSize();
        parents.push_back(parent);
    }
    for (auto parent = parents.rbegin(); parent != parents.rend(); ++parent) {
        if ((*parent)->IsShownOnScreen()) (*parent)->Layout();
    }
    w->Refresh();
}
#ifdef NAT_WX_GTK3
// wxGTK uses real GTK widgets. Scope CSS to the native widget's context;
// never register it on the screen, where it could restyle unrelated controls.
constexpr const char* native_style_key = "nat-wx-native-style";
constexpr const char* background_style_key = "nat-wx-background";
GtkWidget* gtk_widget(wxWindow* w) {
    return w && w->GetHandle() ? GTK_WIDGET(w->GetHandle()) : nullptr;
}
bool apply_css(GtkWidget* widget, const char* key, const std::string& rule,
               guint priority = GTK_STYLE_PROVIDER_PRIORITY_APPLICATION + 1) {
    if (!widget) return false;
    const std::string css = rule.find('{') == std::string::npos
        ? "* { " + rule + " }" : rule;
    GtkCssProvider* provider = gtk_css_provider_new();
    GError* error = nullptr;
    if (!gtk_css_provider_load_from_data(provider, css.c_str(), -1, &error)) {
        if (error) {
            std::fprintf(stderr, "NAT wxGTK CSS: %s\n", error->message);
            g_error_free(error);
        }
        g_object_unref(provider);
        return false;
    }
    GtkStyleContext* context = gtk_widget_get_style_context(widget);
    auto previous = static_cast<GtkCssProvider*>(g_object_get_data(G_OBJECT(widget), key));
    gtk_style_context_add_provider(context, GTK_STYLE_PROVIDER(provider),
                                   priority);
    if (previous) gtk_style_context_remove_provider(context, GTK_STYLE_PROVIDER(previous));
    // The widget owns our provider reference; GTK owns the context reference.
    g_object_set_data_full(G_OBJECT(widget), key, provider, g_object_unref);
    gtk_widget_queue_resize(widget);
    return true;
}
bool apply_button_background(wxWindow* w) {
    auto widget = gtk_widget(w);
    if (!widget || !GTK_IS_BUTTON(widget) ||
        !g_object_get_data(G_OBJECT(widget), native_style_key)) return true;
    const wxColour color = w->GetBackgroundColour();
    if (!color.IsOk()) return true;
    return apply_css(widget, background_style_key,
        "background-color: rgb(" + std::to_string(color.Red()) + "," +
        std::to_string(color.Green()) + "," + std::to_string(color.Blue()) + ");");
}
#endif
wxFont current_font(wxWindow* w) {
    wxFont font = w->GetFont();
    if (!font.IsOk()) font = wxSystemSettings::GetFont(wxSYS_DEFAULT_GUI_FONT);
    return font;
}
}
extern "C" int nat_wx_set_background(int handle, int red, int green, int blue) {
    try {
        auto w = style_window(handle);
        if (!w || !valid_rgb(red, green, blue)) return 0;
        // Native controls may retain theme-specific rendering.
        w->SetBackgroundColour(wxColour(red, green, blue));
        nodes.at(handle).background_set = true;
#ifdef NAT_WX_GTK3
        if (!apply_button_background(w)) return 0;
#endif
        w->Refresh();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_foreground(int handle, int red, int green, int blue) {
    try {
        auto w = style_window(handle);
        if (!w || !valid_rgb(red, green, blue)) return 0;
        w->SetForegroundColour(wxColour(red, green, blue));
        w->Refresh();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_font_size(int handle, int size) {
    try {
        auto w = style_window(handle);
        if (!w || size <= 0) return 0;
        wxFont font = current_font(w);
        if (!font.IsOk()) return 0;
        font.SetPointSize(size);
        w->SetFont(font);
        refresh_geometry(nodes.at(handle));
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_font_weight(int handle, int weight) {
    try {
        auto w = style_window(handle);
        if (!w || weight < 0 || weight > 1) return 0;
        wxFont font = current_font(w);
        if (!font.IsOk()) return 0;
        font.SetWeight(weight == 1 ? wxFONTWEIGHT_BOLD : wxFONTWEIGHT_NORMAL);
        w->SetFont(font);
        refresh_geometry(nodes.at(handle));
        return 1;
    } catch (...) { return 0; }
}

extern "C" int nat_wx_set_native_style(int handle, const char* rule) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || !rule) return 0;
        // The frame-owned menu bar is still outside the content sizer.
        if (it->second.kind == Kind_Menu_Bar && !it->second.window) return 1;
#ifdef NAT_WX_GTK3
        auto w = it->second.window;
        if (!w || !apply_css(gtk_widget(w), native_style_key, rule,
                             GTK_STYLE_PROVIDER_PRIORITY_APPLICATION + 2)) return 0;
        if (it->second.kind == Kind_Button && it->second.background_set &&
            !apply_button_background(w)) return 0;
        refresh_geometry(it->second);
#endif
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_left_aligned(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || (it->second.kind != Kind_Button && it->second.kind != Kind_Label)) return 0;
        it->second.left_aligned = true;
        refresh_geometry(it->second);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_minimum_size(int handle, int width, int height) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || width < 0 || height < 0) return 0;
        if (it->second.kind == Kind_Menu_Bar && !it->second.window) return 1;
        auto w = it->second.window;
        if (!w) return 0;
        const wxSize minimum(width, height);
        it->second.minimum = minimum;
        // A container's requested floor must not override its children's minima.
        if (auto sizer = w->GetSizer()) sizer->SetMinSize(minimum);
        else if (it->second.kind != Kind_Button && it->second.kind != Kind_Label)
            w->SetMinSize(wxSize(width ? width : -1, height ? height : -1));
        refresh_geometry(it->second);
        return 1;
    } catch (...) { return 0; }
}

extern "C" int nat_wx_set_text(int handle, const char* text) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end()) return 0;
        if (it->second.kind == Kind_Text_Entry) {
            static_cast<wxTextCtrl*>(it->second.window)->ChangeValue(wxString::FromUTF8(text));
            return 1;
        }
        if (it->second.kind != Kind_Label) return 0;
        auto label = static_cast<wxStaticText*>(it->second.window);
        std::string plain_text(text);
        label->SetLabelText(wxString::FromUTF8(text));
        it->second.plain_text.swap(plain_text);
        refresh_geometry(it->second);
        return 1;
    } catch (...) { return 0; }
}
extern "C" const char* nat_wx_get_text(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end()) return nullptr;
        if (it->second.kind == Kind_Text_Entry) {
            static std::string text;
            const wxString value = static_cast<wxTextCtrl*>(it->second.window)->GetValue();
            const auto utf8 = value.ToUTF8();
            text = utf8.data() ? utf8.data() : "";
            return text.c_str();
        }
        if (it->second.kind != Kind_Label) return nullptr;
        // Preserve the literal NAT text independently of mnemonic processing.
        return it->second.plain_text.c_str();
    } catch (...) { return nullptr; }
}

extern "C" int nat_wx_set_checked(int handle, int checked) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Checkbox) return 0;
        static_cast<wxCheckBox*>(it->second.window)->SetValue(checked != 0);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_is_checked(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Checkbox) return -1;
        return static_cast<wxCheckBox*>(it->second.window)->GetValue() ? 1 : 0;
    } catch (...) { return -1; }
}

extern "C" int nat_wx_add_item(int handle, const char* text) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Selector) return 0;
        auto choice = static_cast<wxChoice*>(it->second.window);
        const int previous = choice->GetSelection();
        if (choice->Append(wxString::FromUTF8(text)) == wxNOT_FOUND) return 0;
        if (choice->GetSelection() != previous) choice->SetSelection(previous);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_clear_items(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Selector) return 0;
        static_cast<wxChoice*>(it->second.window)->Clear();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_selected(int handle, int index) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || index < 0) return 0;
        if (it->second.kind == Kind_Tab_Bar) {
            auto book = static_cast<wxNotebook*>(it->second.window);
            if (index == 0 || static_cast<size_t>(index) > book->GetPageCount()) return 0;
            book->ChangeSelection(index - 1);
            return 1;
        }
        if (it->second.kind != Kind_Selector) return 0;
        auto choice = static_cast<wxChoice*>(it->second.window);
        if (static_cast<unsigned int>(index) > choice->GetCount()) return 0;
        choice->SetSelection(index - 1);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_get_selected(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end()) return -1;
        if (it->second.kind == Kind_Tab_Bar)
            return static_cast<wxNotebook*>(it->second.window)->GetSelection() + 1;
        if (it->second.kind != Kind_Selector) return -1;
        return static_cast<wxChoice*>(it->second.window)->GetSelection() + 1;
    } catch (...) { return -1; }
}

namespace {
struct Table_Update {
    bool& updating;
    explicit Table_Update(bool& flag) : updating(flag) { updating = true; }
    ~Table_Update() { updating = false; }
    Table_Update(const Table_Update&) = delete;
    Table_Update& operator=(const Table_Update&) = delete;
};
wxListCtrl* table_control(int handle) {
    auto it = nodes.find(handle);
    if (it == nodes.end() || it->second.kind != Kind_Table) return nullptr;
    return static_cast<wxListCtrl*>(it->second.window);
}
}

extern "C" int nat_wx_table_add_column(int handle, const char* title, int width) {
    try {
        auto table = table_control(handle);
        if (!table || table->GetItemCount() != 0 || width <= 0) return 0;
        return table->InsertColumn(table->GetColumnCount(), wxString::FromUTF8(title),
                                   wxLIST_FORMAT_LEFT, width) >= 0;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_width(int handle, int column, int width) {
    try {
        auto table = table_control(handle);
        if (!table || column < 0 || column >= table->GetColumnCount() || width <= 0) return 0;
        return table->SetColumnWidth(column, width);
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_add(int handle, int count, const char* const* cells) {
    try {
        auto table = table_control(handle);
        if (!table || count <= 0 || count != table->GetColumnCount()) return 0;
        std::vector<wxString> values;
        values.reserve(count);
        for (int i = 0; i < count; ++i) values.push_back(wxString::FromUTF8(cells[i]));
        Table_Update guard(nodes.at(handle).updating);
        const long row = table->InsertItem(table->GetItemCount(), values[0]);
        if (row < 0) return 0;
        try {
            for (int i = 1; i < count; ++i) {
                if (!table->SetItem(row, i, values[i])) {
                    table->DeleteItem(row);
                    return 0;
                }
            }
        } catch (...) { table->DeleteItem(row); throw; }
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_remove(int handle, int row) {
    try {
        auto table = table_control(handle);
        if (!table || row < 0 || row >= table->GetItemCount()) return 0;
        Table_Update guard(nodes.at(handle).updating);
        const long old = table->GetNextItem(-1, wxLIST_NEXT_ALL, wxLIST_STATE_SELECTED);
        if (old == row && !table->SetItemState(old, 0, wxLIST_STATE_SELECTED)) return 0;
        if (!table->DeleteItem(row)) {
            if (old == row) table->SetItemState(old, wxLIST_STATE_SELECTED, wxLIST_STATE_SELECTED);
            return 0;
        }
        // Preserve the selected item, not its former index.
        const long expected = old == row ? -1 : (old > row ? old - 1 : old);
        const long current = table->GetNextItem(-1, wxLIST_NEXT_ALL, wxLIST_STATE_SELECTED);
        if (current != expected) {
            if (current >= 0) table->SetItemState(current, 0, wxLIST_STATE_SELECTED);
            if (expected >= 0) table->SetItemState(expected, wxLIST_STATE_SELECTED, wxLIST_STATE_SELECTED);
        }
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_set_cell(int handle, int row, int column, const char* text) {
    try {
        auto table = table_control(handle);
        if (!table || row < 0 || row >= table->GetItemCount() ||
            column < 0 || column >= table->GetColumnCount()) return 0;
        Table_Update guard(nodes.at(handle).updating);
        return table->SetItem(row, column, wxString::FromUTF8(text));
    } catch (...) { return 0; }
}
extern "C" const char* nat_wx_table_get_cell(int handle, int row, int column) {
    try {
        auto table = table_control(handle);
        if (!table || row < 0 || row >= table->GetItemCount() ||
            column < 0 || column >= table->GetColumnCount()) return nullptr;
        static std::string text;
        // A UTF-8 buffer may refer to the wxString's internal storage.
        // Keep the source alive until its bytes have been copied.
        const wxString value = table->GetItemText(row, column);
        const auto utf8 = value.ToUTF8();
        text = utf8.data() ? utf8.data() : "";
        return text.c_str();
    } catch (...) { return nullptr; }
}
extern "C" int nat_wx_table_row_count(int handle) {
    try {
        auto table = table_control(handle);
        return table ? static_cast<int>(table->GetItemCount()) : -1;
    } catch (...) { return -1; }
}
extern "C" int nat_wx_table_column_count(int handle) {
    try {
        auto table = table_control(handle);
        return table ? table->GetColumnCount() : -1;
    } catch (...) { return -1; }
}
extern "C" int nat_wx_table_clear(int handle) {
    try {
        auto table = table_control(handle);
        if (!table) return 0;
        Table_Update guard(nodes.at(handle).updating);
        return table->GetItemCount() == 0 || table->DeleteAllItems();
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_select(int handle, int index) {
    try {
        auto table = table_control(handle);
        if (!table || index < 0 || index > table->GetItemCount()) return 0;
        const long old = table->GetNextItem(-1, wxLIST_NEXT_ALL, wxLIST_STATE_SELECTED);
        const long next = static_cast<long>(index) - 1;
        if (old == next) return 1;
        Table_Update guard(nodes.at(handle).updating);
        if (old >= 0 && !table->SetItemState(old, 0, wxLIST_STATE_SELECTED)) return 0;
        if (next >= 0 && !table->SetItemState(next, wxLIST_STATE_SELECTED, wxLIST_STATE_SELECTED)) {
            if (old >= 0) table->SetItemState(old, wxLIST_STATE_SELECTED, wxLIST_STATE_SELECTED);
            return 0;
        }
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_selected(int handle) {
    try {
        auto table = table_control(handle);
        if (!table) return -1;
        return static_cast<int>(table->GetNextItem(-1, wxLIST_NEXT_ALL, wxLIST_STATE_SELECTED) + 1);
    } catch (...) { return -1; }
}
