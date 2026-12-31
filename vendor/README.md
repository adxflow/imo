# Vendored dependencies

## NAT — Native Ada Application Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `8c5be5523d4cb88f1799f8612aae40eead49a106` (Object Core, upstream main)
- Upstream source tree SHA: `0779c22d4e86df1f6946065df7dbdfaf85a738d8`
- Source tree: `vendor/nat/`
- Local changes to NAT: explicit widget expansion and PNG button icons (IMO integration branch)

The baseline is an exact copy of the complete tracked upstream tree, including
documentation, examples, tests and build scripts. The local patch adds
`Widget_Set_Expansion` / `Set_Expansion` across GTK, wxWidgets, Win32 and
Mock, preserving creation defaults for widgets that do not call the setter.
IMO's shared editor and field panels explicitly grow horizontally, not vertically.
Native top-level and notebook page sizing is unchanged. Shared grid cell
allocation and native control geometry may differ by backend.
The new source and layout regression scenarios have not been built or run. It is stored as ordinary
files, not a submodule. No external NAT checkout or network access is needed
to build IMO. Update deliberately from a known NAT commit and record its SHA
here. Never commit generated build outputs.

NAT remains an independent library. IMO's default business build does not use
NAT. Only the optional desktop frontend imports the bundled NAT project.
The storage and GUI backend choices remain independent.

### Migration from the previous patched snapshot

IMO now uses the upstream portable text-alignment operation on labels and
buttons, upstream minimum sizes, layout expansion and redraw batching.
The previous local GTK CSS extensions and custom menu-bar positioning have
been removed from the IMO frontend. Menus use platform-native placement and
appearance. Native theme details such as card borders, button padding and
table selection colours may differ. The application preserves its shared
colour palette, layout, navigation and business behaviour.

The upstream snapshot contains GTK3, wxWidgets, direct Win32 and Mock
backends. The Win32 backend includes native tabs, file/directory selection
and modal dialogs.

### Build and verification

On Linux, build the IMO GUI with GNAT/GPRbuild and the chosen toolkit
development libraries:

```sh
./src/frontend/gui/build.sh gtk
./bin/imo_gui
./src/frontend/gui/build.sh wxwidgets
./bin/imo_gui
```

For persistent SQLite use `gtk sqlite` or `wxwidgets sqlite` and launch
`./bin/imo_gui_sqlite demo.db`. The Memory GUI remains independent of SQLite.

On Windows (direct Win32, no GTK or wxWidgets required):

```powershell
.\src\frontend\gui\build_win32.bat
.\bin\imo_gui_win32.exe
```

Run the upstream NAT test scripts under Linux and Win32 as appropriate:

```sh
./vendor/nat/tests/run.sh
./vendor/nat/tests/run-gtk.sh
./vendor/nat/tests/run-wx.sh
```

```powershell
.\vendor\nat\tests\run-win32.bat
```

The upstream Object Core passed the reported Mock, GTK and wxWidgets
automated tests in both assertion modes. The user subsequently reported
working IMO GTK and wxWidgets SQLite GUIs in the integration branch.
The local expansion patch has been statically reviewed only; no build,
test or visual verification of this patch has been performed. Recheck all
GUI backends before merging the integration branch.

### PNG icon extension

`NAT.Buttons.Set_Icon` accepts encoded PNG bytes via
`Ada.Streams.Stream_Element_Array`. Empty data removes the icon. NAT owns
the decoded image independently of the caller; invalid image data must not
replace the previous icon. The non-rendering Mock validates PNG chunk framing
and checksums rather than decompressing pixels. IMO embeds the original 20×20
PNG bytes in individual `GUI.Icon` child specifications under
`src/frontend/gui/icons/` and passes them through the public API, without
reading any icon files at runtime. Win32 uses
native WIC decoding and the existing owner-draw button path, with native
bitmap alpha blending. The wxGTK3 path decodes via wxWidgets but attaches
an ordinary GtkImage to its native button, with explicit icon visibility
and whole-group alignment; other wx ports retain wxBitmap buttons.
These changes have not been built or executed.

## NATDB — Native Ada Database Toolkit

- Upstream: https://github.com/adxflow/natdb
- Snapshot: `f8de9fc4c82079eed3bf0aa48824be5c0c514e1d` (upstream main)
- Upstream source tree SHA: `81e076c5ec102bfd90a908e1485f164563173b83`
- Source tree: `vendor/natdb/`
- Local changes: SQLite time binding rejects leap seconds explicitly rather than silently losing the leap flag.

The complete tracked upstream tree is bundled as ordinary files, including
source, project file, examples, tests, documentation and build scripts.
The snapshot includes SQLite, MySQL/MariaDB, Oracle, Memory and Mock backends.
IMO.Database imports the bundled NATDB sources via the source-only imo_natdb.gpr project and uses the SQLite backend.
Apart from the documented leap-second guard, the NATDB snapshot remains unchanged; standalone NATDB examples/tests are excluded from IMO builds to avoid duplicate unit names. SQLite is needed for both temporary
and persistent IMO storage; other NATDB backend compositions are deferred.

### Branch-only Web experiment

The experiment adds an independent NAT Web adapter under
`vendor/nat/src/backend/web/`, plus the isolated `nat_web.gpr` build.
The private backend child packages separate the widget model and HTML
renderer; the transport is now the reusable public `NAT.Web` API under
`vendor/nat/src/web/`, including Requests, Responses and Server, with
private Protocol implementation over the public `NAT.Net` TCP layer. The standalone
`nat_http.gpr` and example `examples/web_server.adb` need no GUI libraries.
The standard NAT project includes the public Web sources as well. Existing
desktop adapter code and upstream NAT are unchanged. The earlier bundled EWS dependency and
its XML/Ada requirement have been removed from the current branch tree.
See [WEB_EXPERIMENT.md](../WEB_EXPERIMENT.md) for limitations and
verification status.

### Branch-only NAT.Net experiment

The standalone TCP layer under `vendor/nat/src/net/` adds the object
contract `NAT.Net.Backend`, compile-time native adapter selection,
controlled Connections and Listeners, and a private lifetime bridge.
Only the concrete native adapter imports GNAT.Sockets. It is built and
tested separately through `vendor/nat/nat_net.gpr`. NAT.Web and the web
GUI now share this transport through the public Net API. The Web, HTTP and
standard NAT projects include the Net sources; desktop adapters remain unchanged.
See [NAT.Net design, usage and tests](nat/NET.md).
This is a local patch on the experimental IMO branch, not an upstream
NAT snapshot change.
