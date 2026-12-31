# Experimental NAT Web backend

**Branch-only proof of concept.** This is an independent browser adapter for
NAT's existing typed backend contract, not a second IMO frontend. The same
`GUI_Main` and `IMO.GUI.Main` generate their widgets through NAT. The Web
composition runs with temporary SQLite only; do not use it with real tenant
data or expose it to a network.

## Build and start

Requirements: GNAT, GPRbuild, SQLite development library, Python 3 for the
optional HTTP smoke test. The web backend uses the Ada runtime and
`GNAT.Sockets` directly. EWS and XML/Ada are no longer required and the
previous vendored EWS source has been removed. From the IMO repository root:

```sh
./build-web.sh
./bin/imo_gui_web
```

Open **http://127.0.0.1:8088/** in your browser. The process runs in the
terminal until exiting through the application or the NAT Web stop button.
A separate `gui_web.gpr` imports `vendor/nat/nat_web.gpr`.
The existing native build projects are unchanged.

Try with synthetic data only. Existing native GTK/wxWidgets/Win32/mock builds
and database migrations are deliberately unchanged.

## Implementation

- `NAT.Backend.Web`: typed driver/wrappers, application lifecycle and event
  dispatch. The ordinary spec-level `NAT.Backend.Selected` renaming selects
  it. The original owner task performs every operation; no Core or other
  concrete backend dependency is introduced.
- `NAT.Backend.Web.Widgets`: explicit widget model and mutations (handles,
  parent/child hierarchy, layout, styling, text, selections and tables).
  The driver owns the single instance.
- `NAT.Backend.Web.HTML`: read-only rendering of widget state to the original
  HTML/CSS/JavaScript controls, escaping browser text and encoding PNG icons.
  It does not depend on IMO or HTTP.
- `NAT.Backend.Web.HTTP`: HTTP/1.0 and HTTP/1.1 request parsing, form
  decoding and response framing on an accepted socket. One request per
  connection. Only GET / and POST /event with URL-encoded form data
  are supported.
- `NAT.Backend.Web.Server`: synchronous loopback socket listener
  (**127.0.0.1:8088**), connection lifetime and socket timeouts. Its
  `Run (Handler, Continue)` is controlled by NAT's application lifecycle;
  it invokes HTTP.Serve on the same owner task.

The transport rejects ambiguous Content-Length, transfer/content encoding,
duplicate form names, malformed percent escapes and invalid headers. It
bounds headers to 16 KiB, POST bodies to 256 KiB and request reading with
socket timeouts and a total read deadline. It handles fragmented reads and
partial writes; Content-Length counts the UTF-8 bytes, not characters.
Host must be the exact loopback authority and POST Origin must match.
Replies are not cacheable or frameable, and load no external resources.
POSTs carry a view revision to prevent stale row actions. Callback exceptions
propagate on the original NAT/IMO owner task.

This remains a local single-user experiment, not a security-reviewed HTTP
service. There is no authentication, TLS, multi-user isolation, general
routing, keep-alive or chunked transfer support. Do not expose it to a network.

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

This builds and starts the temporary IMO GUI and probes the Ada HTTP
transport using Python: fragmented requests, valid HTTP framing and
security headers, Host/Origin checks, rejected malformed/oversize requests,
actual navigation, saving a synthetic property with escaped UTF-8 characters,
stale-form rejection, selecting the correct record, fail-closed deletion and
clean exit. Port 8088 must be free.

**Verification status:** the EWS-free Ada HTTP backend compiled and ran
successfully in the user's browser before the server/listener extraction.
The new package split requires fresh compilation and runtime verification.
GNAT/GPRbuild are not available in the editing environment; do not merge
until the tests and a real browser check pass.
