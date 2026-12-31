# Experimental NAT Web backend

**Branch-only proof of concept.** This is an independent browser adapter for
NAT's existing typed backend contract, not a second IMO frontend. The same
`GUI_Main` and `IMO.GUI.Main` generate their widgets through NAT. The Web
composition runs with temporary SQLite only; do not use it with real tenant
data or expose it to a network.

## Build and start

Requirements: GNAT, GPRbuild, SQLite development library, XML/Ada development
library (EWS's dependency), Python 3 for the optional HTTP smoke test.

EWS 1.11.0 is bundled as library source under `vendor/ews/` at upstream
commit `17517ec52b96488d433ec1d49946d74441d57a1e`. No separate checkout,
EWS_DIR setting or EWS installation is needed. XML/Ada remains a system
build dependency. From the IMO repository root:

```sh
./build-web.sh
./bin/imo_gui_web
```

Open **http://127.0.0.1:8088/** in your browser. The process runs in the
terminal until exiting through the application or the NAT Web stop button.
A separate `gui_web.gpr` imports `vendor/nat/nat_web.gpr`, which imports
`../ews/ews.gpr` directly. The existing native build projects do not import
EWS or XML/Ada.

Try with synthetic data only. Existing native GTK/wxWidgets/Win32/mock builds
and database migrations are deliberately unchanged.

## Implementation

- `NAT.Backend.Web` is a new concrete backend, selected through the ordinary
  spec-level `NAT.Backend.Selected` renaming in the Web source directory.
  Its typed wrapper scaffold is adapted from the bundled Mock implementation;
  it does not depend on Mock or Core. Browser state is owned by this adapter.
- `NAT.Backend.Web_HTTP` uses EWS's `HTTP.Request` and `HTTP.Response` APIs
  for parsing and framing. It owns a small synchronous socket loop to bind
  **127.0.0.1:8088**, rather than calling `EWS.Server.Serve`, which binds all
  interfaces and invokes its handlers in a separate Ada task.
- All GUI events execute on the original NAT/IMO owner task. The HTML renderer
  maps widgets and layouts to ordinary HTML, CSS and form controls; it has no
  dependency on the IMO schema or business objects. Form POSTs carry a view
  revision; stale requests cannot accidentally act on a different row.
- Browser text is HTML-escaped. The loopback server rejects other Host values
  and POSTs without the matching local Origin. Replies are not cacheable or
  frameable. No external frontend resources are loaded. This is not a
  security-reviewed HTTP service: no authentication, multi-user isolation,
  TLS or comprehensive hostile-request/resource-limit hardening.

## Scope and limitations

This initial implementation targets windows, panels, labels, buttons,
entries, checkboxes, selectors, tables, tabs, menus, layout and basic styling.
PNG button icons are embedded as data URLs. Browser interaction submits a
form and re-renders the current view; it is not an asynchronous desktop or
WebSocket backend. Text changes are delivered together with the next form
event (or Enter). Table activation/double-click, menu separators, native file
pickers, window close, native sizing fidelity, nested/custom modal dialogs
and synchronous confirmation are not implemented. Confirmation always returns
false and shows a notice; destructive operations are never auto-confirmed.
File dialogs return no path. No persistent database target is offered in this
experiment.

## Test

```sh
./tests/run-web.sh
```

This builds and starts the temporary IMO GUI and probes EWS using Python:
loopback/Host/Origin checks, actual navigation, saving a synthetic property
with escaped characters, stale-form rejection, selecting the correct record,
fail-closed deletion and clean exit. Port 8088 must be free.

**Verification status:** the Ada toolchain was unavailable in the preparation
environment. The build and HTTP smoke test are provided but not yet verified
with GNAT or a real browser. Do not merge this branch into main until the
experiment has been compiled, tested and reviewed.

EWS is a vendored upstream dependency:
<https://github.com/simonjwright/ews>. Its package metadata declares
GPL-3.0-or-later with the GCC Runtime Library Exception 3.1. The original
library source, GPR project, license texts and metadata are preserved in
`vendor/ews/`; generator, demo and standalone build tooling are not bundled.
See [vendor/README.md](vendor/README.md) for provenance.
