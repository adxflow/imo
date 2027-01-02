#include "nat_wx.h"
#include <wx/wx.h>
#include <wx/mstream.h>
#include <wx/imagpng.h>
#include <wx/settings.h>
#include <wx/choice.h>
#include <wx/notebook.h>
#include <wx/listctrl.h>
#include <wx/menu.h>
#include <wx/filedlg.h>
#include <wx/dirdlg.h>
#include <wx/msgdlg.h>
#include <wx/wupdlock.h>
#ifdef NAT_WX_GTK3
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
    bool OnInit() override {
        SetExitOnFrameDelete(false);
        if (!wxImage::FindHandler(wxBITMAP_TYPE_PNG)) wxImage::AddHandler(new wxPNGHandler);
        return true;
    }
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
    wxMenuBar* bar; wxMenu* menu; wxMenuItem* item; int parent; wxSizer* actions; int minimum_width; int minimum_height;
    int text_alignment; // 0 = native default, 1..3 = explicit alignment
    std::vector<std::unique_ptr<wxWindowUpdateLocker>> update_locks;
    // Omitted aggregate members are value-initialized (C++11).
    wxSizer* grid_cell; // owned by the parent's grid sizer
    bool grid_grow_row;
    std::vector<long long> column_events;
};
std::map<int, Node> nodes;

// Grid columns retain the existing default grow policy. Rows only grow
// when a child explicitly requests vertical expansion.
void clear_grid_rows(wxFlexGridSizer* grid) {
    const size_t cols = grid->GetCols();
    const size_t rows = (grid->GetItemCount() + cols - 1) / cols;
    for (size_t row = 0; row < rows; ++row)
        if (grid->IsRowGrowable(row)) grid->RemoveGrowableRow(row);
}
void refresh_grid_rows(Node& parent) {
    auto grid = static_cast<wxFlexGridSizer*>(parent.content);
    clear_grid_rows(grid);
    const size_t cols = grid->GetCols();
    for (size_t i = 0; i < grid->GetItemCount(); ++i) {
        auto slot = grid->GetItem(i);
        for (const auto& pair : nodes) {
            if (pair.second.grid_cell == slot->GetSizer() && pair.second.grid_grow_row) {
                if (!grid->IsRowGrowable(i / cols)) grid->AddGrowableRow(i / cols, 1);
                break;
            }
        }
    }
}
int last = 0;
bool running = false;
bool stop_requested = false;
// A stop invalidates already posted NAT callbacks, even on a later Run.
unsigned long long event_epoch = 0;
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
        // Lockers hold native window pointers. Release them before wxEntryCleanup
        // destroys the remaining windows, not during static map destruction.
        for (auto& pair : nodes) pair.second.update_locks.clear();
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
        if (pair.second.event != event && pair.second.activation != event &&
            std::find(pair.second.column_events.begin(), pair.second.column_events.end(), event) == pair.second.column_events.end()) continue;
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
    if (!loop_active() || stop_requested ||
        (generation && (!active_custom || generation != modal_generation ||
                        !active_modal->IsModal()))) return;
    if (click && !click(event)) {
        if (active_modal && active_modal->IsModal()) active_modal->EndModal(wxID_CANCEL);
        else if (running) wxTheApp->ExitMainLoop();
    }
    // A stop from a modal child first ends that modal. Once the outer
    // callback returns, the application loop is again the active loop.
    if (running && stop_requested && !active_modal) wxTheApp->ExitMainLoop();
}
void post_event(long long event, nat_click click) {
    if (!loop_active() || stop_requested || !event) return;
    const int owner = event_dialog(event);
    if (owner && owner != active_custom) return;
    const auto generation = owner ? modal_generation : 0;
    const auto epoch = event_epoch;
    wxTheApp->CallAfter([event, click, generation, epoch]() {
        if (epoch == event_epoch) deliver_event(event, click, generation);
    });
}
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
    if (!running || stop_requested) return;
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
        // Menus are owned by their native frame/menu hierarchy, not by sizers.
        if (kind == Kind_Menu_Bar && p->second.kind == Kind_Window) {
            auto frame = static_cast<wxFrame*>(p->second.window);
            if (frame->GetMenuBar()) return 0;
            std::unique_ptr<wxMenuBar> bar(new wxMenuBar);
            nodes.emplace(id, Node{kind, nullptr, 0, nullptr, 0, nullptr, 0, {},
                                   false, false, 0, bar.get(), nullptr, nullptr, parent});
            try { frame->SetMenuBar(bar.get()); }
            catch (...) { nodes.erase(id); throw; }
            bar.release();
            return id;
        }
        if (kind == Kind_Menu && p->second.kind == Kind_Menu_Bar) {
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
            dialog->SetClientSize(width, height);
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
            frame->SetClientSize(width, height);
            frame->SetSizer(new wxBoxSizer(wxVERTICAL));
            frame->Bind(wxEVT_CLOSE_WINDOW, [frame, id](wxCloseEvent& e) {
                if (e.CanVeto()) e.Veto();
                auto it = nodes.find(id);
                if (it != nodes.end()) it->second.update_locks.clear();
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
            auto control = new wxStaticText(p->second.window, wxID_ANY, wxEmptyString);
            w.reset(control);
            control->SetLabelText(label);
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
                if (!loop_active() || stop_requested || it == nodes.end() || it->second.updating ||
                    it->second.selection_pending) return;
                const int owner = event_dialog(event);
                if (owner && owner != active_custom) return;
                const auto generation = owner ? modal_generation : 0;
                it->second.selection_pending = true;
                const auto epoch = event_epoch;
                wxTheApp->CallAfter([id, event, click, generation, epoch]() {
                    if (epoch != event_epoch) return;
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
            control->Bind(wxEVT_LIST_COL_CLICK, [id, click](wxListEvent& e) {
                auto it = nodes.find(id);
                const int col = e.GetColumn();
                if (it != nodes.end() && col >= 0 && static_cast<size_t>(col) < it->second.column_events.size())
                    post_event(it->second.column_events[col], click);
            });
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
                if (parent_node.mode == 2) {
                    // A grid item normally expands on both axes at once.
                    // Two box sizers allow independent horizontal/vertical
                    // growth without changing the native widget or its parent.
                    std::unique_ptr<wxBoxSizer> cell(new wxBoxSizer(wxVERTICAL));
                    std::unique_ptr<wxBoxSizer> line(new wxBoxSizer(wxHORIZONTAL));
                    line->Add(w.get(), 1, wxEXPAND);
                    cell->Add(line.get(), 1, wxEXPAND);
                    line.release();
                    parent_node.content->Add(cell.get(), 0, wxEXPAND);
                    nodes.at(id).grid_cell = cell.release();
                } else {
                    parent_node.content->Add(w.get(),
                        ((kind == Kind_Panel && expand) || kind == Kind_Table || kind == Kind_Tab_Bar) ? 1 : 0,
                        flags | border, parent_node.spacing);
                }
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
            if (it->second.grid_cell) {
                auto& parent = nodes.at(it->second.parent);
                auto grid = static_cast<wxFlexGridSizer*>(parent.content);
                auto cell = it->second.grid_cell;
                auto line = cell->GetItem(static_cast<size_t>(0))->GetSizer();
                clear_grid_rows(grid); // before row indices can change
                if (!grid->Detach(cell)) {
                    refresh_grid_rows(parent);
                    return 0;
                }
                line->Detach(w);
                delete cell;
                it->second.grid_cell = nullptr;
                it->second.grid_grow_row = false;
                refresh_grid_rows(parent);
            } else if (it->second.kind != Kind_Dialog) {
                if (auto parent = w->GetParent())
                    for (const auto& pair : nodes)
                        if (pair.second.window == parent && pair.second.content)
                            pair.second.content->Detach(w);
            }
            it->second.update_locks.clear();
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
            wxSize minimum = window->GetSizer()->GetMinSize();
            if (it->second.minimum_width > minimum.x) minimum.x = it->second.minimum_width;
            if (it->second.minimum_height > minimum.y) minimum.y = it->second.minimum_height;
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
extern "C" int nat_wx_begin_update(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Window) return 0;
        auto& node = it->second;
        if (!node.window->IsShown()) return 1;
        std::unique_ptr<wxWindowUpdateLocker> lock(new wxWindowUpdateLocker(node.window));
        node.update_locks.push_back(std::move(lock));
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_end_update(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Window) return 0;
        auto& node = it->second;
        if (node.update_locks.empty()) return 1;
        // The local locker thaws even if the final layout fails.
        auto lock = std::move(node.update_locks.back());
        node.update_locks.pop_back();
        if (node.update_locks.empty()) node.window->Layout();
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_run(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Application || running || active_modal) return 0;
        bool visible = false;
        for (const auto& pair : nodes)
            if (pair.second.kind == Kind_Window && pair.second.window->IsShown()) visible = true;
        if (!visible) return 1;
        // OnRun may enable exit-on-last-frame by default; use MainLoop
        // directly so only NAT controls the end of each session loop.
        wxTheApp->SetExitOnFrameDelete(false);
        stop_requested = false;
        running = true;
        wxTheApp->MainLoop();
        running = false;
        stop_requested = false;
        return 1;
    } catch (...) { running = false; stop_requested = false; return 0; }
}

extern "C" int nat_wx_stop(int handle) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Application) return 0;
        if (!running || stop_requested) return 1;
        stop_requested = true;
        ++event_epoch;
        for (auto& pair : nodes) pair.second.selection_pending = false;
        if (active_modal) {
            if (active_modal->IsModal()) active_modal->EndModal(wxID_CANCEL);
            // deliver_event exits the outer loop after modal unwinding.
        } else {
            wxTheApp->ExitMainLoop();
        }
        return 1;
    } catch (...) { return 0; }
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
        const auto epoch = event_epoch;
        for (int i = 0; i < count; ++i)
            wxTheApp->CallAfter([event, click, generation, epoch]() {
                if (epoch == event_epoch) deliver_event(event, click, generation);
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
        if (p == nodes.end() || p->second.kind != Kind_Window || active_modal || stop_requested || kind < 0 || kind > 2) return -1;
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
        if (p == nodes.end() || p->second.kind != Kind_Window || active_modal || stop_requested || mode < 0 || mode > 2) return nullptr;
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
        if (it == nodes.end() || it->second.kind != Kind_Dialog || active_modal || stop_requested) return -1;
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
        return it->second.menu->AppendSeparator() ? 1 : 0;
    } catch (...) { return 0; }
}

extern "C" int nat_wx_layout(int handle, int mode, int padding, int spacing, int columns) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() ||
            (it->second.kind != Kind_Window && it->second.kind != Kind_Panel &&
             it->second.kind != Kind_Dialog && it->second.kind != Kind_Tab) ||
            columns <= 0 || mode < 0 || mode > 2 || padding < 0 || spacing < 0) return 0;
        auto w = it->second.window;
        if (it->second.content->GetItemCount() != 0) return 0;
        std::unique_ptr<wxSizer> inner;
        if (mode == 2) {
            std::unique_ptr<wxFlexGridSizer> grid(new wxFlexGridSizer(columns, spacing, spacing));
            for (int col = 0; col < columns; ++col) grid->AddGrowableCol(col, 1);
            inner = std::move(grid);
        }
        else inner.reset(new wxBoxSizer(mode == 0 ? wxVERTICAL : wxHORIZONTAL));
        auto content = inner.get();
        if (it->second.kind == Kind_Dialog) {
            // Replace only the content slot. The native response row is independent.
            auto root = w->GetSizer();
            auto slot = root->GetItem(static_cast<size_t>(0));
            if (!slot || slot->GetSizer() != it->second.content) return 0;
            // AssignSizer releases the old, empty content sizer.
            slot->AssignSizer(inner.release());
            content->SetContainingWindow(w);
            slot->SetBorder(padding);
            slot->SetFlag(wxEXPAND | wxALL);
        } else {
            std::unique_ptr<wxBoxSizer> outer(new wxBoxSizer(wxVERTICAL));
            outer->Add(content, 1, wxEXPAND | wxALL, padding);
            inner.release();
            outer->SetMinSize(wxSize(it->second.minimum_width, it->second.minimum_height));
            w->SetSizer(outer.release());
        }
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
#ifdef NAT_WX_GTK3
    auto widget = w->GetHandle() ? GTK_WIDGET(w->GetHandle()) : nullptr;
    auto image = node.kind == Kind_Button && widget && GTK_IS_BUTTON(widget)
        ? gtk_button_get_image(GTK_BUTTON(widget)) : nullptr;
    if (image) {
        // Keep explicit PNG icons visible even when the GTK theme hides
        // images on text buttons. The native GtkButton owns the image widget.
        gtk_button_set_always_show_image(GTK_BUTTON(widget), TRUE);
        image = gtk_button_get_image(GTK_BUTTON(widget));
        if (image) gtk_widget_show(image);
        // Align the whole image/label group, not only a nested GtkLabel.
        if (node.text_alignment) {
            auto child = gtk_bin_get_child(GTK_BIN(widget));
            if (child) gtk_widget_set_halign(child, node.text_alignment == 1
                ? GTK_ALIGN_START : node.text_alignment == 3
                ? GTK_ALIGN_END : GTK_ALIGN_CENTER);
        }
    } else if (node.text_alignment) {
        while (widget && !GTK_IS_LABEL(widget) && GTK_IS_BIN(widget)) {
            widget = gtk_bin_get_child(GTK_BIN(widget));
            if (widget) gtk_widget_set_halign(widget, GTK_ALIGN_FILL);
        }
        if (widget && GTK_IS_LABEL(widget)) {
            gtk_widget_set_halign(widget, GTK_ALIGN_FILL);
            gtk_label_set_xalign(GTK_LABEL(widget), (node.text_alignment - 1) * 0.5f);
        }
    }
#endif
    update_text_minimum(w, wxSize(node.minimum_width, node.minimum_height));
    std::vector<wxWindow*> parents;
    for (auto parent = w->GetParent(); parent; parent = parent->GetParent()) {
        parent->InvalidateBestSize();
        parents.push_back(parent);
    }
    // Lay out from the outside in, using the new parent allocations.
    if (w->IsTopLevel() && w->IsShownOnScreen()) w->Layout();
    for (auto parent = parents.rbegin(); parent != parents.rend(); ++parent)
        if ((*parent)->IsShownOnScreen()) (*parent)->Layout();
    if (!w->IsTopLevel() && w->GetSizer() && w->IsShownOnScreen()) w->Layout();
    w->Refresh();
}
wxFont current_font(wxWindow* w) {
    wxFont font = w->GetFont();
    if (!font.IsOk()) font = wxSystemSettings::GetFont(wxSYS_DEFAULT_GUI_FONT);
    return font;
}
}
extern "C" int nat_wx_set_minimum_size(int handle, int width, int height) {
    try {
        auto w = style_window(handle);
        if (!w || width < 0 || height < 0) return 0;
        const wxSize minimum(width == 0 ? -1 : width, height == 0 ? -1 : height);
        auto& node = nodes.at(handle);
        node.minimum_width = width;
        node.minimum_height = height;
        if (w->GetSizer()) w->GetSizer()->SetMinSize(wxSize(width, height));
        if (w->IsTopLevel()) w->SetMinClientSize(minimum);
        else if (node.kind != Kind_Label && node.kind != Kind_Button)
            w->SetMinSize(minimum);
        refresh_geometry(node);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_expansion(int handle, int horizontal, int vertical) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || !it->second.window) return 0;
        auto& node = it->second;
        if (node.kind == Kind_Window || node.kind == Kind_Dialog || node.kind == Kind_Tab)
            return 1; // frame and notebook page geometry are native
        auto& parent = nodes.at(node.parent);
        if (node.grid_cell) {
            auto slot = node.grid_cell->GetItem(static_cast<size_t>(0));
            auto item = slot->GetSizer()->GetItem(node.window);
            if (!item) return 0;
            slot->SetProportion(vertical ? 1 : 0);
            item->SetProportion(horizontal ? 1 : 0);
            node.grid_grow_row = vertical != 0;
            refresh_grid_rows(parent);
        } else {
            auto item = parent.content->GetItem(node.window);
            if (!item) return 0;
            const bool along = parent.mode == 1 ? horizontal != 0 : vertical != 0;
            const bool cross = parent.mode == 1 ? vertical != 0 : horizontal != 0;
            const int border = parent.mode == 1 ? wxRIGHT : wxBOTTOM;
            item->SetProportion(along ? 1 : 0);
            item->SetFlag(border | (cross ? static_cast<int>(wxEXPAND) : 0));
        }
        refresh_geometry(node);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_button_set_icon(int handle, const void* data, size_t size) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || it->second.kind != Kind_Button) return 0;
        auto button = static_cast<wxButton*>(it->second.window);
        wxBitmap bitmap;
        if (size != 0) {
            if (!data) return 0;
            wxLogNull quiet;
            wxMemoryInputStream stream(data, size);
            wxImage image;
            if (!image.LoadFile(stream, wxBITMAP_TYPE_PNG) || !image.IsOk()) return 0;
            bitmap = wxBitmap(image);
            if (!bitmap.IsOk()) return 0;
        }
#ifdef NAT_WX_GTK3
        auto widget = button->GetHandle() ? GTK_WIDGET(button->GetHandle()) : nullptr;
        if (widget && GTK_IS_BUTTON(widget)) {
            // Use the ordinary GTK image widget on wxGTK, just as the direct
            // GTK backend does. Do not mix it with wx's bitmap-state widgets.
            // GtkImage keeps a reference to the pixbuf independently of bitmap.
            GtkWidget* picture = nullptr;
            if (bitmap.IsOk()) {
                auto pixels = bitmap.GetPixbuf();
                if (!pixels) return 0;
                picture = gtk_image_new_from_pixbuf(pixels);
                if (!picture) return 0;
            }
            gtk_button_set_image_position(GTK_BUTTON(widget), GTK_POS_LEFT);
            gtk_button_set_always_show_image(GTK_BUTTON(widget), picture != nullptr);
            gtk_button_set_image(GTK_BUTTON(widget), picture);
        } else
#endif
        {
            // Other wx ports use their native bitmap button API.
            button->SetBitmap(bitmap, wxLEFT);
        }
        refresh_geometry(it->second);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_text_alignment(int handle, int alignment) {
    try {
        auto it = nodes.find(handle);
        if (it == nodes.end() || alignment < 0 || alignment > 2) return 0;
        auto w = it->second.window;
        if (it->second.kind == Kind_Button) {
            long flags = w->GetWindowStyleFlag() & ~(wxBU_LEFT | wxBU_RIGHT);
            if (alignment == 0) flags |= wxBU_LEFT;
            else if (alignment == 2) flags |= wxBU_RIGHT;
            w->SetWindowStyleFlag(flags);
        } else if (it->second.kind == Kind_Label) {
            long flags = w->GetWindowStyleFlag() & ~(wxALIGN_RIGHT | wxALIGN_CENTER_HORIZONTAL);
            if (alignment == 1) flags |= wxALIGN_CENTER_HORIZONTAL;
            else if (alignment == 2) flags |= wxALIGN_RIGHT;
            w->SetWindowStyleFlag(flags);
        } else return 0;
        it->second.text_alignment = alignment + 1;
        refresh_geometry(it->second);
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_set_background(int handle, int red, int green, int blue) {
    try {
        auto w = style_window(handle);
        if (!w || !valid_rgb(red, green, blue)) return 0;
        // Native controls may retain theme-specific rendering.
        w->SetBackgroundColour(wxColour(red, green, blue));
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

extern "C" int nat_wx_table_add_column(int handle, const char* title, int width, long long event) {
    try {
        auto table = table_control(handle);
        if (!table || table->GetItemCount() != 0 || width <= 0) return 0;
        auto text = wxString::FromUTF8(title);
        auto& events = nodes.at(handle).column_events;
        events.push_back(event);
        try {
            if (table->InsertColumn(table->GetColumnCount(), text, wxLIST_FORMAT_LEFT, width) < 0) {
                events.pop_back(); return 0;
            }
        } catch (...) { events.pop_back(); return 0; }
        return 1;
    } catch (...) { return 0; }
}
extern "C" int nat_wx_table_title(int handle, int column, const char* title) {
    try {
        auto table = table_control(handle);
        if (!table || column < 0 || column >= table->GetColumnCount()) return 0;
        wxListItem item;
        item.SetMask(wxLIST_MASK_TEXT);
        item.SetText(wxString::FromUTF8(title));
        return table->SetColumn(column, item);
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
extern "C" int nat_wx_table_row_background(int handle, int row, int red, int green, int blue) {
    try {
        auto table = table_control(handle);
        if (!table || row < 0 || row >= table->GetItemCount()) return 0;
        Table_Update guard(nodes.at(handle).updating);
        table->SetItemBackgroundColour(row, wxColour(red, green, blue));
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
