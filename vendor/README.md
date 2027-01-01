# Vendored dependency

## NAT — Native Ada Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `a63fb6214c707ffebe7e65aea5537925c157278d` (upstream main)
- Upstream source tree SHA: `a696ebd7363dd19f158f3e5d5fe632e9505134b0`
- Source tree: `vendor/nat/`
- Local patches: none

The full tracked upstream tree is bundled as ordinary files, including its
module projects, source, examples, tests and documentation. No external
checkout or submodule is required. Update deliberately from a known NAT
commit and record its SHA and tree here. Never commit generated build outputs.

IMO imports `nat_database.gpr` for its SQLite storage and `nat_gui.gpr`
only for its optional desktop frontend. Both import the empty NAT root.
NAT.Net and NAT.Web are present in the snapshot but are not linked by IMO.
The former separate NATDB snapshot and duplicated source-only GPR project
have been removed. The previous explicit leap-second rejection is retained
in IMO.Database.Values, not as a local patch to NAT.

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
