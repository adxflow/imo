# Vendored dependency

## NAT — Native Ada Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `3767e30af6d0714698c8a0966a91de3168f6f563` (upstream main)
- Upstream source tree SHA: `0c9e0af8570f7a13ca8b2c25588ba49978576fc6`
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
and persistent modes use SQLite through NAT.Database. The current version-17 schema,
IDs, time format and application-defined fixed-point text mappings are
unchanged by this NAT update. No database migration is required.

## Verification

Run the IMO suites from the repository root:

```sh
./tests/run.sh
./tests/run-sqlite.sh
./tests/run-gui.sh
./build-gui.sh gtk sqlite
./tests/run-gui-web.sh
```

The current custom modal and preceding row-background updates have not been built or tested, by request.
For the preceding snapshot, the IMO business, Mock GUI and Web GUI suites passed,
including the typed bank-table column sorting and the new NAT mock event and
backend-contract tests. GTK/SQLite compiled and linked against installed GTK
runtime libraries; no native display was available. The wxWidgets Ada adapter
compiled, but its C++ adapter requires wx development headers. Win32 native
compilation/runtime must be verified on Windows (the Linux ABI does not match
its existing 32-bit C long assumptions).

To test a bundled NAT module independently:

```sh
cd vendor/nat
python3 tests/check-modules.py
./tests/database/run-sqlite.sh
./tests/gui/run.sh
./tests/net/run.sh
./tests/web/run.sh
```
