# Vendored dependencies

## NAT — Native Ada Application Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `e43bd34b51880c2834dcd5b94f1534005eb8f2fa`
- Source tree: `vendor/nat/`

This directory is based on the complete tracked source tree of that upstream
commit, including its documentation, examples, tests and build scripts, with the local layout patch described below.
It is stored as ordinary files, not a submodule. No external NAT checkout
or network access is needed to build the IMO GUI.

NAT remains an independent project. Update this copy deliberately from a
known upstream commit and record its SHA here. The bundled tree has local layout patches: NAT.Panels.Create accepts an optional Expand parameter (default True). GTK and wxWidgets respect it in box layouts; the mock accepts it without rendering. The wxWidgets grid layout distributes spare width across all columns. The wxWidgets label adapter measures plain text using the current font, refreshes the minimum size on text/font changes and relayouts visible ancestors from the outside in. Its C++11 native geometry regression runs as part of `vendor/nat/tests/run-wx.sh`. The GTK presentation patch also gives panels a paintable event-box surface when a background is set, supports left-aligned text, minimum sizes and scoped native CSS declarations or complete local rules via Widgets (including table selection states), and allows menu bars to be appended after an existing header (Menus.Create At_Top => False). wxWidgets also honors minimum sizes and, when built against wxGTK3, forwards scoped native CSS and label/button alignment to the underlying GTK3 widgets. This lets the same application navigation style work on both Linux backends without renderer-specific code in IMO. Other wx ports retain native styling; native menu bars remain outside the content layout. The mock keeps its non-rendering defaults. No GTK-specific types leak into IMO. Keep these patches isolated and reconcile them deliberately when updating NAT. Never commit generated build outputs. IMO's default build does not use NAT.

The local redraw-batching extension adds `Window.Begin_Update` and
`Window.End_Update` to NAT.Windows. The wxWidgets adapter uses
`wxWindowUpdateLocker` to suppress intermediate redraws, supports nested
batches, performs the final layout before thawing, and releases outstanding
locks before native destruction. GTK and mock keep their default no-op
presentation behavior. IMO batches page switches and refreshes, updating only
the previous and newly selected navigation buttons. Native regression coverage
checks a rebuilt page, nested batches, retained menus and teardown while frozen.
Compilation and visual verification of this local extension are pending.

GNAT/GPRbuild and the chosen native toolkit's system development libraries
(GTK 3 or wxWidgets) are still required for the native GUI. wxGTK3 builds also require `pkg-config` and the GTK 3 development headers/libraries (`libgtk-3-dev` on Debian/Ubuntu). The shared `vendor/nat/wx-env.sh` supplies the GTK flags only for wxGTK3. The wx native regression verifies sidebar dimensions, text alignment and flat button borders before and after navigation selection.

## Experimental direct Win32 backend (IMO local preview)

The additional `win32` build selection is a Windows x64, Ada-only NAT
driver using Unicode Win32 calls. It supports native frames, panels, labels, buttons, single-line edits,
checkboxes (`BUTTON`/`BS_AUTOCHECKBOX`), selectors (`COMBOBOX`), tables
(`SysListView32`, report mode) and native `HMENU` menu bars, items and
separators. The core receives deferred user change, selection and activation
events. Programmatic setters remain silent; native tables own their cells.
The experimental IMO GUI build adds content-based vertical/horizontal box
layout and uniform grid cells, minimum sizes, native system menu positioning,
owned GDI brushes for window/panel/label/entry/button backgrounds, label/entry/table/button
text colours, table backgrounds and native Segoe UI fonts (default 10 pt).
Unstyled panels inherit their closest painted ancestor's background. Explicitly
coloured native BUTTON controls use BS_OWNERDRAW for flat colour, left alignment,
pressed and focus feedback; native hit testing and events are unchanged.
Selectors, checkboxes and unstyled buttons retain Windows system rendering. Empty
Win32 selectors are disabled; adding the first item enables them without
selecting it. The native dropdown fits the item count up to ten rows, with
scrolling for longer lists. List changes, font changes and layout use the
same native row-height calculation. This is a local presentation patch; the
shared NAT API and other backends are unchanged. Native
CSS remains an optional no-op; the native window supports nested redraw
batches via WM_SETREDRAW. The outer batch performs layout without immediate
per-widget painting, then invalidates client content and child borders while
leaving the native menu/title bar out of the explicit redraw. Hidden windows
are not thawed accidentally; close, destruction and exceptional exit release
an outstanding suspension. Standard information,
warning, error and Yes/No confirmation dialogs use MessageBoxW (No is the
default). File dialogs, custom dialogs and tabs remain unsupported.

The developer confirmed the identical IMO frontend running natively on Windows
without wxWidgets or GTK (including field-level validation). Use the independent experimental target (keeps console diagnostics
and does not overwrite the wxWidgets executable):

```powershell
.\src\frontend\gui\build_win32.bat
.\bin\imo_gui_win32.exe
```

For the shared GUI component smoke test:

```powershell
.\src\frontend\gui\build_win32.bat test_gui_components.adb
.\bin\test_gui_components.exe
```

The screenshot confirmed the original IMO/Win32 build. The follow-up
presentation fixes still need a Windows rebuild and visual check; exact
native metrics and themes may differ.

From the repository root in PowerShell:

```powershell
.\vendor\nat\build-win32.bat
.\vendor\nat\bin\win32\win32_preview.exe
```

The launcher uses the existing Windows toolchain (or `NAT_TOOLCHAIN` on
override). No wxWidgets or GTK development libraries are needed. The preview
keeps the console subsystem so startup exceptions remain visible. Resize the window, edit the name, toggle the checkbox, select an item,
select/double-click a table row and activate Datei > Info / Beenden.
The status label shows the respective events. Run the six existing public API
regression tests (including styles) and the Win32-specific update-batching
and selector sizing regressions in both assertion modes:

```powershell
.\vendor\nat\tests\run-win32.bat
```

At commit ef1d92e the developer reported all seven tests passing in both
assertion modes. The added selector sizing regression and visual verification
of this change are pending; the editing environment lacks GNAT/GPRbuild and
Windows.
