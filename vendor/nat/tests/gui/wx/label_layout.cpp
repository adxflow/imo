// Native geometry regression: dynamic labels, minimum sizes and redraw batching.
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
    const int menu_bar = create(9, frame);
    const int menu = create(10, menu_bar, "Navigation");
    const int menu_item = create(11, menu, "Overview");
    const int header = create(2, frame);
    require(nat_wx_layout(header, 1, 8, 8, 1), "horizontal layout");
    const int brand = create(4, header, "Header");
    auto brand_label = find_label("Header");
    const int spacer = create(2, header);
    const int right = create(4, header, "Right");
    require(nat_wx_set_text(brand, "A longer header with literal & text"), "header text");
    require(nat_wx_set_font_size(brand, 18), "header font");
    require(nat_wx_set_font_weight(brand, 1), "header weight");

    const int body = create(2, frame);
    require(nat_wx_layout(body, 1, 0, 0, 1), "body layout");
    const int sidebar = create(2, body, "", 0, 0, 0);
    require(nat_wx_layout(sidebar, 0, 10, 5, 1), "sidebar layout");
    require(nat_wx_set_minimum_size(sidebar, 250, 0), "sidebar width");
    const int nav = create(3, sidebar, "Navigation");
    auto button = dynamic_cast<wxButton*>(wxWindow::FindWindowByLabel("Navigation"));
    require(button != nullptr, "find navigation button");
    require(nat_wx_set_background(nav, 247, 249, 250), "navigation background");
    require(nat_wx_set_text_alignment(nav, 0), "navigation alignment");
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
    require(button->GetParent()->GetSize().x >= 250, "sidebar width not applied");
    require(button->GetSize().y >= 32, "navigation height not applied");
#ifdef NAT_WX_GTK3
    auto native = GTK_WIDGET(button->GetHandle());
    require(GTK_IS_BUTTON(native), "native GTK button");
    auto child = native_label(native);
    require(GTK_IS_LABEL(child) && gtk_label_get_xalign(GTK_LABEL(child)) == 0.0f,
            "navigation text is not left-aligned");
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
    // Font changes must preserve alignment.
    child = native_label(native);
    require(GTK_IS_LABEL(child) && gtk_label_get_xalign(GTK_LABEL(child)) == 0.0f,
            "navigation alignment lost after selection");
#endif
    // A real page switch keeps the frame, menu and sidebar alive.
    auto frame_window = dynamic_cast<wxFrame*>(brand_label->GetParent()->GetParent());
    require(frame_window != nullptr, "find frame");
    auto native_menu = frame_window->GetMenuBar();
    require(native_menu != nullptr, "native menu");
    require(!nat_wx_begin_update(nav), "non-window update accepted");
    require(nat_wx_begin_update(frame), "begin page update");
    require(frame_window->IsFrozen(), "frame is not frozen");
    require(nat_wx_begin_update(frame), "nested begin update");
    require(nat_wx_destroy(value), "destroy old page value");
    require(nat_wx_destroy(content), "destroy old page");
    const int new_content = create(2, body);
    const int new_value = create(4, new_content, "New page");
    auto new_label = find_label("New page");
    require(new_label->IsFrozen(), "new widget is not frozen");
    require(nat_wx_set_font_size(new_value, 22), "new page font");
    require(nat_wx_show(body), "layout rebuilt page");
    require(nat_wx_end_update(frame), "nested end update");
    require(frame_window->IsFrozen(), "nested batch thawed too early");
    require(nat_wx_end_update(frame), "end page update");
    require(!frame_window->IsFrozen() && !new_label->IsFrozen(), "widgets remain frozen");
    require(frame_window->GetMenuBar() == native_menu, "menu was recreated");
    require(nat_wx_end_update(frame), "unmatched end is harmless");
    wxTheApp->Yield(true);
    check_fits(new_label);

    // Expansion in a native grid: independent axes, live changes and removal
    // of a growable row must retain normal widget ownership.
    const int expansion_frame = create(1, app, "NAT expansion", 500, 300);
    require(nat_wx_layout(expansion_frame, 2, 8, 8, 2), "expansion grid");
    const int fixed_height = create(4, expansion_frame, "Expansion A");
    const int growing_height = create(4, expansion_frame, "Expansion B");
    auto a = find_label("Expansion A");
    auto b = find_label("Expansion B");
    require(nat_wx_set_expansion(fixed_height, 1, 0), "horizontal expansion");
    require(nat_wx_set_expansion(growing_height, 1, 1), "both-axis expansion");
    require(nat_wx_show(expansion_frame), "show expansion grid");
    wxTheApp->Yield(true);
    require(a->GetSize().x > a->GetBestSize().x, "grid horizontal growth missing");
    require(b->GetSize().y > a->GetSize().y, "grid vertical growth missing");
    require(nat_wx_set_expansion(fixed_height, 0, 0), "reset growth");
    wxTheApp->Yield(true);
    require(a->GetSize().x <= a->GetBestSize().x, "fixed label still expands");
    require(nat_wx_destroy(growing_height), "destroy vertically expanding grid child");
    require(nat_wx_destroy(fixed_height), "destroy fixed grid child");
    require(nat_wx_destroy(expansion_frame), "destroy expansion grid");

    // Destroying a still-frozen frame must release its lock before native destruction.
    require(nat_wx_begin_update(frame), "begin final update");
    for (int handle : {new_value, new_content, nav, sidebar, body, right, spacer,
                       brand, header, menu_item, menu, menu_bar, frame, app})
        require(nat_wx_destroy(handle), "destroy");
    std::cout << "wx presentation test passed\n";
}
