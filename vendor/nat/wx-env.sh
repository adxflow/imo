# Shared wxWidgets build flags. Source this file from the native build scripts.
NAT_WX_CXXFLAGS=$(wx-config --cxxflags)
NAT_WX_LIBS=$(wx-config --libs)
case "$(wx-config --selected-config)" in
    *gtk3*)
        # wxGTK3 already runs on GTK3; use scoped GTK styling for its native controls.
        NAT_WX_CXXFLAGS="$NAT_WX_CXXFLAGS -DNAT_WX_GTK3 $(pkg-config --cflags gtk+-3.0)"
        NAT_WX_LIBS="$NAT_WX_LIBS $(pkg-config --libs gtk+-3.0)"
        ;;
esac
export NAT_WX_CXXFLAGS NAT_WX_LIBS
