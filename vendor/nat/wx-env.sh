# Shared wxWidgets build flags. Source this file from the native build scripts.
NAT_WX_CXXFLAGS=$(wx-config --cxxflags)
NAT_WX_LIBS=$(wx-config --libs)
case "$(wx-config --selected-config)" in
    *gtk3*)
        # wxGTK3 exposes native GTK3 controls for text alignment.
        gtk_cxxflags=$(pkg-config --cflags gtk+-3.0)
        gtk_libs=$(pkg-config --libs gtk+-3.0)
        NAT_WX_CXXFLAGS="$NAT_WX_CXXFLAGS -DNAT_WX_GTK3 $gtk_cxxflags"
        NAT_WX_LIBS="$NAT_WX_LIBS $gtk_libs"
        ;;
esac
export NAT_WX_CXXFLAGS NAT_WX_LIBS
