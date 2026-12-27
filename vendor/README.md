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
known upstream commit and record its SHA here. The bundled tree has local layout patches: NAT.Panels.Create accepts an optional Expand parameter (default True). GTK and wxWidgets respect it in box layouts; the mock accepts it without rendering. The wxWidgets grid layout distributes spare width across all columns. The wxWidgets label adapter measures plain text using the current font, refreshes the minimum size on text/font changes and relayouts visible ancestors from the outside in. Its C++11 native geometry regression runs as part of `vendor/nat/tests/run-wx.sh`. The GTK presentation patch also gives panels a paintable event-box surface when a background is set, supports left-aligned text, minimum sizes and scoped native CSS declarations or complete local rules via Widgets (including table selection states), and allows menu bars to be appended after an existing header (Menus.Create At_Top => False). wxWidgets also honors minimum sizes and, when built against wxGTK3, forwards scoped native CSS and label/button alignment to the underlying GTK3 widgets. This lets the same application navigation style work on both Linux backends without renderer-specific code in IMO. On wxGTK3 `Menus.Create (At_Top => False)` uses the native `wxMenuBar` itself as a child of the frame's content sizer, with the same `wxMenu` and `wxMenuItem` ownership and deferred NAT events as the ordinary menu bar. The embedded bar respects minimum sizes and scoped CSS. This uses wxGTK3 menu and window operations present in wxWidgets 3.0 as well as newer versions; it does not depend on `wxNativeWindow`. `At_Top => True` retains the ordinary frame-owned wx menu bar. Other wx ports retain native styling and frame-owned menus. The mock keeps its non-rendering defaults. No GTK-specific types leak into IMO. Keep these patches isolated and reconcile them deliberately when updating NAT. Never commit generated build outputs. IMO's default build does not use NAT.

GNAT/GPRbuild and the chosen native toolkit's system development libraries
(GTK 3 or wxWidgets) are still required for the native GUI. wxGTK3 builds also require `pkg-config` and the GTK 3 development headers/libraries (`libgtk-3-dev` on Debian/Ubuntu). The shared `vendor/nat/wx-env.sh` supplies the GTK flags only for wxGTK3. The wx native regression verifies sidebar dimensions, text alignment and flat button borders before and after navigation selection. On wxGTK3 it also checks menu bar placement and minimum height, native item activation and menu destruction.
