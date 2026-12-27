// Native geometry regression: plain text, font changes and dynamic labels.
#include "nat_wx.h"
#include <wx/wx.h>
#include <cstdlib>
#include <iostream>
#include <initializer_list>

namespace {
void require(bool ok, const char* message) {
    if (!ok) {
        std::cerr << "wx label layout: " << message << '\n';
        std::exit(EXIT_FAILURE);
    }
}

int create(int kind, int parent, const char* text = "", int width = 0, int height = 0) {
    const int handle = nat_wx_create(kind, parent, text, width, height, 0, 0, nullptr, 1);
    require(handle != 0, "create");
    return handle;
}

wxStaticText* find_label(const char* text) {
    auto label = dynamic_cast<wxStaticText*>(wxWindow::FindWindowByLabel(wxString::FromUTF8(text)));
    require(label != nullptr, "find label");
    return label;
}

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

    const int body = create(2, frame);
    const int value = create(4, body, "0");
    auto value_label = find_label("0");
    require(nat_wx_set_font_size(value, 24), "metric font");
    require(nat_wx_set_font_weight(value, 1), "metric weight");

    require(nat_wx_show(frame), "show frame");
    wxTheApp->Yield(true);
    check_fits(brand_label);
    check_fits(value_label);

    require(nat_wx_set_text(value, "1234.56 m²"), "metric text");
    require(nat_wx_set_font_size(value, 30), "larger metric font");
    require(nat_wx_set_text(brand, "Updated header with literal & text"), "update header");
    wxTheApp->Yield(true);
    check_fits(brand_label);
    check_fits(value_label);

    for (int handle : {value, body, right, spacer, brand, header, frame, app})
        require(nat_wx_destroy(handle), "destroy");
    std::cout << "wx label layout test passed\n";
}
