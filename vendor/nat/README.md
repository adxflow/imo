# NAT — Native Ada Toolkit

Modular, native Ada 2012 libraries, not an application framework. Use any
module directly, without unrelated GUI/database dependencies.

## Modules

```text
src/
  nat.ads
  gui/
    public/
    core/
    backend/            mock, gtk, wxwidgets, win32, web
  database/
    public/
    backend/            sqlite, mysql, oracle, native, mock
  net/
    backend/native/
  web/
examples/               separate directories per module
tests/
  gui/                  GUI tests and runners (Mock, GTK, wxWidgets, Win32)
  database/             shared and backend-specific database tests and runners
  net/                  TCP Ada/Python tests and runner
  web/                  HTTP Ada/Python tests and runner
  check-modules.py       cross-module architecture check
```

| Module | GPR project | Dependencies (excluding Ada runtime and native driver libraries) |
| --- | --- | --- |
| NAT | nat.gpr | None; empty namespace |
| NAT.GUI | nat_gui.gpr | NAT only |
| NAT.Database | nat_database.gpr | NAT only |
| NAT.Net | nat_net.gpr | NAT only |
| NAT.Web | nat_web.gpr | NAT.Net |
| Browser GUI | nat_gui_web.gpr | NAT.Web (and NAT.Net transitively) |

There is no global framework session shared
between GUI, database, network and HTTP. GUI session ownership remains local
to the existing GUI implementation. NAT.Web and the single-user browser GUI
are experimental, loopback-only by default and not production Internet servers.

## Build and examples

Install GNAT and GPRbuild, plus only the native libraries needed by the selected backend.
Run each command from the repository root.

### GUI

```sh
./build-gtk.sh                         # GTK3
./bin/hello
./build-wx.sh                          # wxWidgets
./bin/hello
# Windows CMD: build-win32.bat, then bin\win32\hello.exe
gprbuild -p -P nat_gui.gpr             # default Mock (no visible GUI)
gprbuild -p -P nat_gui_web.gpr         # browser GUI
./bin/web/hello                        # http://127.0.0.1:8088/
```

GTK/wx builds need their installed development packages and a graphical display;
Win32 uses the native adapter. Browser GUI needs no desktop GUI library.
The separate web project keeps the native GUI module independent of HTTP.
The shared `examples/gui/preview.adb` example uses only the public GUI API.
After building the selected backend, run `./bin/preview` (GTK/wxWidgets),
`bin\win32\preview.exe` (Windows) or `./bin/web/preview` (browser).

### Database

```sh
./build-sqlite.sh
./bin/database/sqlite/db_hello
./build-native.sh
./bin/database/native/db_hello
```

Use `NAT_DATABASE_BACKEND=sqlite|native|mock|mysql|oracle` as a GPR scenario
(`-XNAT_DATABASE_BACKEND=native`), or the corresponding build script.
Use NAT_DATABASE_MYSQL_* and NAT_DATABASE_ORACLE_* for the native client settings.
SQLite requires libsqlite3; Native/Mock are Ada-only.

```ada
with NAT.Database.Backend;
with NAT.Database.Backend.Selected;

procedure Main is
   DB : NAT.Database.Backend.Selected.Database_Type;
begin
   DB.Open;  -- Backend default
   DB.Execute ("CREATE TABLE Person (id INTEGER)");
   DB.Close;
end Main;
```

The database API provides native Open overloads, class-wide prepared statements,
six native data types, one-based indices and typed Set/Get. Explicit connection
configuration belongs to the selected driver.

### Network and HTTP

```sh
gprbuild -p -P nat_net.gpr
./bin/net/enabled/net_echo_server
# In another terminal: ./bin/net/enabled/net_echo_client
gprbuild -p -P nat_web.gpr
./bin/web_server                       # http://127.0.0.1:8088/
```

NAT.Web.Server.Run calls a request handler on the caller's task. Its
explicit limited Server_Type overload additionally allows a handler to
finish its pending response and enter Run_Nested on the same listener.
The outer handler resumes afterward without sending its response twice.
No additional task or socket listener is introduced for a nested loop.

Application projects import only the modules they use. Native GPR clients
provide the appropriate toolkit and linker flags (see the module documentation).

## Verification

```sh
python3 tests/check-modules.py
./tests/gui/run.sh                  # GUI Mock, both assertion modes
./tests/gui/run-gtk.sh              # GTK3 (display required)
./tests/gui/run-wx.sh               # wxWidgets (display required)
# Windows CMD: tests\gui\run-win32.bat
./tests/net/run.sh
./tests/web/run.sh
./tests/database/run-sqlite.sh
./tests/database/run-native.sh
./tests/database/run-mock.sh             # database Mock, not GUI Mock
# Optional disposable configured DB servers / native clients:
./tests/database/run-mysql.sh
./tests/database/run-oracle.sh
./tests/database/run-bulk.sh native
```

GUI, Net and Database provide tests in both assertion modes
(`NAT_ASSERTIONS=enabled|disabled` as a GPR scenario). HTTP includes framing,
robustness and load regressions. Run the suites on the intended platforms
and drivers before relying on them.

## Detailed documentation

- [GUI](docs/GUI.md) and [GUI design](docs/GUI_DESIGN.md)
- [Database](docs/DATABASE.md), [Database design](docs/DATABASE_DESIGN.md) and [Native SQL](docs/NATIVE_SQL.md)
- [TCP networking](docs/NET.md) and [Net design](docs/NET_DESIGN.md)
- [Architecture](DESIGN.md)
