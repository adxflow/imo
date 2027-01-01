# Vendored dependency

## NAT — Native Ada Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `7dee64da4bb948f194c369fef3f018edd0250b27` (upstream main)
- Upstream source tree SHA: `cf9a23878fbc74d23c49080e33d081457b2f84d7`
- Source tree: `vendor/nat/`
- Local patches: none

The full tracked upstream tree is bundled as ordinary files, including its
module projects, source, examples, tests and documentation. No external
checkout or submodule is required. Update deliberately from a known NAT
commit and record its SHA and tree here. Never commit generated build outputs.

IMO imports `nat_database.gpr` for its SQLite storage and `nat_gui.gpr`
for its optional desktop frontend. The experimental browser GUI imports
`nat_gui_web.gpr` instead, which brings in NAT.Web and NAT.Net transitively.
The application library and desktop GUI do not link those network modules.
The former separate NATDB snapshot and duplicated source-only GPR project
have been removed. Time values are passed directly to NAT.Database's
typed interface.

Storage selection remains independent of the GUI backend. Both temporary
and persistent modes use SQLite through NAT.Database. The version-14 schema,
IDs, time format and application-defined fixed-point text mappings are
unchanged. No migration of an existing version-14 database is required.

## Verification

Run the IMO suites from the repository root:

```sh
./tests/run.sh
./tests/run-sqlite.sh
./tests/run-gui.sh
./build-gui.sh gtk sqlite
./tests/run-gui-web.sh
```

The three IMO suites passed with GNAT 14.2.0 in both assertion modes.
The GUI suite uses the Mock backend; both native GTK storage configurations
also compiled and linked. Native desktop interaction was not exercised because
a display could not be opened in the verification environment. The optional Win32 and
wxWidgets builds retain the existing build entry points.

To test a bundled NAT module independently:

```sh
cd vendor/nat
python3 tests/check-modules.py
./tests/database/run-sqlite.sh
./tests/gui/run.sh
./tests/net/run.sh
./tests/web/run.sh
```
