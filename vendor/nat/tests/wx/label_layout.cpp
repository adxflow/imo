// Native geometry regression: dynamic labels, flat navigation and an embedded menu bar.
#include "nat_wx.h"
#include <wx/wx.h>
#ifdef NAT_WX_GTK3
#include <gtk/gtk.h>
#endif
#include <cstdlib>
#include <iostream>
#include <initializer_list>

namespace {
void require(bool ok, const char* message) {
    if (!ok) {
        std::cerr << "wx presentation: " << message << '\n';
        std::exit(EXIT_FAILURE);
    }
}

int create(int kind, int parent, const char* text = "", int width = 0, int height = 0, int expand = 1) {
    const int handle = nat_wx_create(kind, parent, text, width, height, 0, 0, nullptr, expand);
    require(handle != 0, "create");
    return handle;
}

wxStaticText* find_label(const char* text) {
    auto label = dynamic_cast<wxStaticText*>(wxWindow::FindWindowByLabel(wxString::FromUTF8(text)));
    require(label != nullptr, "find label");
    return label;
}

#ifdef NAT_WX_GTK3
int menu_activations = 0;
int on_menu_activate(long long event) {
    require(event == 123, "unexpected menu event ID");
    ++menu_activations;
    return 0; // Exit the NAT loop after the deferred activation.
}
GtkWidget* first_child(GtkWidget* widget) {
    GList* children = gtk_container_get_children(GTK_CONTAINER(widget));
    auto result = children ? GTK_WIDGET(children->data) : nullptr;
    g_list_free(children);
    return result;
}
GtkWidget* native_label(GtkWidget* widget) {
    while (widget && !GTK_IS_LABEL(widget) && GTK_IS_BIN(widget))
        widget = gtk_bin_get_child(GTK_BIN(widget));
    return widget;
}
#endif

void check_fits(wxStaticText* label) {
    const wxSize extent = label->GetTextExtent(label->GetLabelText());
    const wxSize size = label->GetClientSize();
    require(size.x >= extent.x && size.y >= extent.y, "allocated label is smaller than its text");
}
}

int main() {
    const int app = create(0, 0);
    const int frame = create(1, app, "NAT label layout", 720, 400);
    const int header = create(2, frame);
    require(nat_wx_layout(header, 1, 8, 8, 1), "horizontal layout");
    const int brand = create(4, header, "Header");
    auto brand_label = find_label("Header");
    const int spacer = create(2, header);
    const int right = create(4, header, "Right");
    require(nat_wx_set_text(brand, "A longer header with literal & text"), "header text");
    require(nat_wx_set_font_size(brand, 18), "header font");
    require(nat_wx_set_font_weight(brand, 1), "header weight");

#ifdef NAT_WX_GTK3
    const int bar = create(9, frame, "", 0, 0, 0);
    require(nat_wx_set_minimum_size(bar, 0, 32), "menu bar minimum height");
    require(nat_wx_set_native_style(bar,
        "background-color: #ffffff; background-image: none; border-bottom: 1px solid #d5d9dc;"),
        "menu bar CSS");
    const int menu = create(10, bar, "File");
    const int action = nat_wx_create(11, menu, "Open", 0, 0, 0, 123, on_menu_activate, 1);
    require(action != 0, "menu item");
    require(nat_wx_menu_add_separator(menu), "menu separator");
    require(nat_wx_create(9, frame, "", 0, 0, 0, 0, nullptr, 1) == 0,
            "duplicate menu bar accepted");
#endif
    const int body = create(2, frame);
    require(nat_wx_layout(body, 1, 0, 0, 1), "body layout");
    const int sidebar = create(2, body, "", 0, 0, 0);
    require(nat_wx_layout(sidebar, 0, 10, 5, 1), "sidebar layout");
    require(nat_wx_set_minimum_size(sidebar, 250, 0), "sidebar width");
    const int nav = create(3, sidebar, "Navigation");
    auto button = dynamic_cast<wxButton*>(wxWindow::FindWindowByLabel("Navigation"));
    require(button != nullptr, "find navigation button");
    require(nat_wx_set_background(nav, 247, 249, 250), "navigation background");
    require(nat_wx_set_native_style(nav,
        "border: none; box-shadow: none; background-image: none; border-radius: 3px;"
        " padding: 6px 12px; min-height: 20px;"), "navigation CSS");
    require(nat_wx_set_left_aligned(nav), "navigation alignment");
    require(nat_wx_set_minimum_size(nav, 0, 32), "navigation minimum height");
    const int content = create(2, body);
    const int value = create(4, content, "0");
    auto value_label = find_label("0");
    require(nat_wx_set_font_size(value, 24), "metric font");
    require(nat_wx_set_font_weight(value, 1), "metric weight");

    require(nat_wx_show(frame), "show frame");
    wxTheApp->Yield(true);
    check_fits(brand_label);
    check_fits(value_label);
#ifdef NAT_WX_GTK3
    auto header_window = brand_label->GetParent();
    auto frame_window = header_window->GetParent();
    auto sizer = frame_window->GetSizer();
    require(sizer && sizer->GetItemCount() == 3, "menu not in frame layout");
    auto menu_window = sizer->GetItem(static_cast<size_t>(1))->GetWindow();
    auto body_window = sizer->GetItem(static_cast<size_t>(2))->GetWindow();
    require(menu_window && body_window, "missing layout widgets");
    require(dynamic_cast<wxMenuBar*>(menu_window) != nullptr, "embedded bar is not a wxMenuBar");
    require(static_cast<wxFrame*>(frame_window)->GetMenuBar() == nullptr,
            "embedded menu was also installed above the header");
    require(menu_window->GetPosition().y >= header_window->GetPosition().y + header_window->GetSize().y &&
            body_window->GetPosition().y >= menu_window->GetPosition().y + menu_window->GetSize().y,
            "menu bar is not between header and body");
    require(menu_window->GetSize().y >= 32, "menu bar height not applied");
    auto native_bar = GTK_WIDGET(menu_window->GetHandle());
    require(GTK_IS_MENU_BAR(native_bar), "embedded menu is not a native GTK menu bar");
    auto menu_item = first_child(native_bar);
    require(GTK_IS_MENU_ITEM(menu_item), "missing top-level menu");
    auto submenu = gtk_menu_item_get_submenu(GTK_MENU_ITEM(menu_item));
    require(GTK_IS_MENU(submenu), "missing submenu");
    auto native_action = first_child(submenu);
    require(GTK_IS_MENU_ITEM(native_action), "missing native menu action");
#endif
    require(button->GetParent()->GetSize().x >= 250, "sidebar width not applied");
    require(button->GetSize().y >= 32, "navigation height not applied");
#ifdef NAT_WX_GTK3
    auto native = GTK_WIDGET(button->GetHandle());
    require(GTK_IS_BUTTON(native), "native GTK button");
    auto child = native_label(native);
    require(GTK_IS_LABEL(child) && gtk_label_get_xalign(GTK_LABEL(child)) == 0.0f,
            "navigation text is not left-aligned");
    auto context = gtk_widget_get_style_context(native);
    GtkBorder border;
    gtk_style_context_get_border(context, GTK_STATE_FLAG_NORMAL, &border);
    require(border.left == 0 && border.right == 0 && border.top == 0 && border.bottom == 0,
            "navigation button still has a native border");
#endif
    require(nat_wx_set_background(nav, 219, 234, 248), "selected navigation color");
    require(nat_wx_set_font_weight(nav, 1), "selected navigation weight");

    require(nat_wx_set_text(value, "1234.56 m²"), "metric text");
    require(nat_wx_set_font_size(value, 30), "larger metric font");
    require(nat_wx_set_text(brand, "Updated header with literal & text"), "update header");
    wxTheApp->Yield(true);
    check_fits(brand_label);
    check_fits(value_label);

    require(button->GetSize().y >= 32, "navigation minimum lost after font change");
#ifdef NAT_WX_GTK3
    // State updates must retain the scoped flat style and alignment.
    gtk_style_context_get_border(context, GTK_STATE_FLAG_NORMAL, &border);
    require(border.left == 0 && border.right == 0 && border.top == 0 && border.bottom == 0,
            "navigation style lost after selection");
    child = native_label(native);
    require(GTK_IS_LABEL(child) && gtk_label_get_xalign(GTK_LABEL(child)) == 0.0f,
            "navigation alignment lost after selection");
#endif
#ifdef NAT_WX_GTK3
    // Exercise the real GTK signal, not only the backend's synthetic event queue.
    wxTheApp->CallAfter([native_action]() { gtk_menu_item_activate(GTK_MENU_ITEM(native_action)); });
    require(nat_wx_run(app), "embedded menu event loop");
    require(menu_activations == 1, "embedded menu activation not delivered exactly once");
    for (int handle : {action, menu, bar})
        require(nat_wx_destroy(handle), "embedded menu destruction");
#endif
    for (int handle : {value, content, nav, sidebar, body, right, spacer, brand, header, frame, app})
        require(nat_wx_destroy(handle), "destroy");
    std::cout << "wx presentation test passed\n";
}
