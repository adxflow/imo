# Experimental NAT Web backend

**Branch-only proof of concept.** This is an independent browser adapter for
NAT's existing typed backend contract, not a second IMO frontend. The same
`GUI_Main` and `IMO.GUI.Main` generate their widgets through NAT. The Web
composition runs with temporary SQLite only; do not use it with real tenant
data or expose it to a network.

## Build and start

Requirements: GNAT, GPRbuild, SQLite development library, Python 3 for the
optional HTTP smoke test. The web backend uses the standalone `NAT.Net` TCP layer.
Only its native adapter imports `GNAT.Sockets`. EWS and XML/Ada are no longer required and the
previous vendored EWS source has been removed. From the IMO repository root:

```sh
./build-web.sh
./bin/imo_gui_web
```

Open **http://127.0.0.1:8088/** in your browser. The process runs in the
terminal until exiting through the application or the NAT Web stop button.
A separate `gui_web.gpr` imports `vendor/nat/nat_web.gpr`.
The standalone HTTP and standard NAT projects also include the Net sources;
the native GUI adapters are unchanged.

Try with synthetic data only. Existing native GTK/wxWidgets/Win32/mock builds
and database migrations are deliberately unchanged.

## Standalone NAT.Web API

The same HTTP implementation is available as a public optional component,
independent of any GUI backend or database. Build and run the example from
the IMO repository root:

```sh
gprbuild -p -P vendor/nat/nat_http.gpr
./vendor/nat/bin/web_server
```

Open http://127.0.0.1:8088/ (stop with Ctrl-C). The example is
`vendor/nat/examples/web_server.adb`:

```ada
with NAT.Web.Server;
with NAT.Web.Requests;  use NAT.Web.Requests;
with NAT.Web.Responses; use NAT.Web.Responses;

procedure Web_Server is
   procedure Handle_Request
     (Request : Request_Type; Response : in out Response_Type) is
      pragma Unreferenced (Request);
   begin
      Set_Content (Response, "<h1>Hello World!</h1>");
   end Handle_Request;
begin
   NAT.Web.Server.Run
     (Handler => Handle_Request'Access, Port => 8088);
end Web_Server;
```

`NAT.Web.Requests` provides the method, path (without query), original
target, case-insensitive headers, normalized content type, URL-decoded
parameters and the raw body. URL-encoded name=value form fields take
precedence over query fields. `NAT.Web.Responses` defaults to 200 OK
and HTML UTF-8; handlers may set the status, content type, content and
custom headers. Content is a byte string; JSON can be passed directly,
but no JSON serializer is included. Framing headers remain internal.
`NAT.Web.Server.Run` accepts a port (default 8088) and an optional Continue
callback. If absent, the synchronous loop runs until process exit.
When supplied, it is checked between requests and at regular idle accept
timeouts (250 ms); it does not interrupt an active request.
The same API is available from the standard NAT project, without a
dependency on any desktop GUI library when using the standalone build.

The server deliberately binds only IPv4 loopback, uses one request per
connection and supports GET, POST, PUT, PATCH, DELETE, HEAD and OPTIONS.
Routes are defined by the handler. Host must match the loopback authority;
when supplied, Origin must match that authority as well. A standalone
non-browser client can omit Origin; the IMO GUI still requires Origin
on POST. No authentication, TLS, compression, chunked transfer, keep-alive
or general multi-user/network service is claimed. Use only locally.
The request header/body limits are 16 KiB / 256 KiB and POST requires
Content-Length. Header names and URL-encoded parameter names cannot be
duplicated within a request header/parameter map; header setters reject
control-character injection. Only final response statuses are supported.

Standalone tests (ports 8088 and 8089 must be free):

```sh
./vendor/nat/tests/run-http.sh
```

The standalone suite starts actual Ada server processes and exercises them
over TCP on loopback, without mocking the transport. It checks response
status, headers, byte-exact UTF-8 and binary bodies, HEAD/204/304 framing,
redirects, request parsing, size boundaries, malformed requests, fragmented
data, stalled and aborted connections, total read deadline, duplicate
listener failure, idle shutdown, callback failure and server restart.

By default, the load test sends 10,000 requests: half sequential, half from
eight concurrent clients. Every request has a unique ID and the response
must reproduce the ID and payload exactly; the handler's count must match
the number sent. No request is retried. The suite reports throughput and
p50/p95/p99/maximum latency, checks idle socket/descriptor counts on Linux,
and reports RSS before and after the load (not a proof of leak freedom).

For a longer workload:

```sh
NAT_HTTP_REQUESTS=100000 NAT_HTTP_WORKERS=16 ./vendor/nat/tests/run-http.sh
```

The request count must be between 2 and 1,000,000, and the worker count
between 1 and 16. Stop any running example before testing. Larger workloads
depend on the host's available sockets, ephemeral ports and other resources.
There is no imposed performance target: measurements are for the local
machine. Concurrent clients exercise a synchronous single-handler server,
not parallel handler execution. This is a regression and local stress suite,
not an exhaustive HTTP conformance or production security certification.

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
- `NAT.Web.Requests` and `NAT.Web.Responses`: the reusable typed public
  API, with state defined in the namespace's private part.
- `NAT.Web.Server`: synchronous accept loop and handler dispatch on the
  original caller task. The driver invokes this same public server,
  routes GET / and POST /event itself and gates browser POSTs on Origin
  and URL-encoded form content.
- Private `NAT.Web.Protocol`: HTTP request parsing, field validation and
  response framing. It has no application callback or raw socket access.
- `NAT.Net.Listeners` and `NAT.Net.Connections`: transport and controlled
  resource ownership. The native Net backend alone manages GNAT sockets.
  There is only one TCP implementation and one HTTP implementation.

The transport rejects ambiguous Content-Length, transfer/content encoding,
duplicate form names, malformed percent escapes and invalid headers. It
bounds headers to 16 KiB, POST bodies to 256 KiB and request reading with
three-second receive timeouts and a five-second total read deadline. It
handles fragmented reads; NAT.Net handles partial writes. Content-Length
counts the UTF-8 bytes, not characters.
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

**Verification status:** before this transport migration the user compiled
and passed the standalone HTTP suite including 100,000 requests, the GUI
integration suite and the independent NAT.Net interoperability and
100,000-connection load suite. The combined implementation and new
regressions require a fresh Ada build and runtime verification.
GNAT/GPRbuild are not available in the editing environment.
