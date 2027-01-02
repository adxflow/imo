# IMO — Immobilienverwaltung

> Simple by design. Safe by construction. Built to last.

IMO is an independent property management application written in Ada. The project follows the architecture philosophy of NAT and establishes a consistent approach for future ADX business applications, including WAWI (Warenwirtschaft).

## Architecture

| Area | Responsibility |
| --- | --- |
| Public | Simple, strongly typed application API |
| Model | Independent shared types, records and vectors |
| Core | Business rules, relationships, validation and calculations |
| Database | Typed table storage using NAT.Database |
| Frontend | Optional desktop or browser GUI, CLI or API |

```text
Frontend (optional)
        |
      Public
        |
       Core
        |
    IMO.Database (selected body)
        |
    NAT.Database.Backend
        |
    SQLite (initial integration)
```

Model is independent of storage. Core and Database use the same typed Model records; Public aliases those types. IMO.Database replaces the previous IMO.Backend, Memory and SQL packages. Each table has one singular package, e.g. IMO.Database.Invoice, with Save, Get, Delete and Get_List. The private Storage generic shares SQL CRUD and Values preserves the existing exact storage format. The common `IMO.Database` specification lives in `src/database/`; the build selects the matching body in `src/database/<backend>` with `NAT_DATABASE_BACKEND`. That body directly owns the connection, schema and backend-specific write start; no separate driver wrapper is needed. The SQLite public initializer is supplied by the SQLite composition. The table packages, Storage and Values continue to use NAT.Database directly for prepared statements, commit and rollback. The complete NAT toolkit is bundled under `vendor/nat`. The business project imports `vendor/nat/nat_database.gpr` directly; the optional GUI imports `vendor/nat/nat_gui.gpr` (desktop) or `vendor/nat/nat_gui_web.gpr` (browser). IMO uses only SQLite.

### Core organization

- `IMO.Core` — application context, typed Database access and shared validation.
- `IMO.Core.Properties` — Property rules and storage operations.
- `IMO.Core.Buildings` — Building rules and Property relationships.
- `IMO.Core.Units` — Unit rules and Building relationships.
- `IMO.Core.Metertypes`, `Building_Meters`, `Unit_Meters`, `Building_Meter_Readings` and `Unit_Meter_Readings` — metering rules, validation and relationships.

The public application interface is independent of this internal organization.

## Business hierarchy

```text
Property (Liegenschaft / Verwaltungsobjekt)
└── Building (Gebäude)
    ├── Invoice
    ├── Building_Meter
    │   └── Building_Meter_Reading
    └── Unit (Nutzungseinheit)
        ├── Unit_Meter
        │   └── Unit_Meter_Reading
        └── Lease ── Tenant (Mieter)
            ├── Rent
            ├── Payment
            ├── Deposit
            └── Billing

Metertype ── referenced by both meter entities
```

A Property is the economic management object and may have zero or more Buildings; each Building has exactly one Property. A Building may have zero or more Units; each Unit has exactly one Building. The source API uses English business names; German presentation labels can be provided by a frontend.

## Public API

Application: Initialize, Is_Initialized, Shutdown.

All business identifiers use the single Id_Type defined in IMO.Model.Types and exposed through IMO.Types, with the common No_Id sentinel. Model and Public use Id_Type directly; entity Model packages are independent of one another.

### Object API

Create, Open, Save, Delete, Get_* and Set_*.

Object API example:

```ada
IMO.Application.Initialize;

Property.Create;
Property.Set_Name ("Sonnenhof");
Property.Save;

Building.Create (Property);
Building.Set_Name ("Building A");
Building.Save;

Unit.Create (Building);
Unit.Set_Name ("Unit 1");
Unit.Set_Area (85.50);
Unit.Set_Floor (2);
Unit.Save;

IMO.Application.Shutdown;
```

The application exposes an explicitly initialized default temporary SQLite context. Business objects are prepared with Create, loaded with Open, and stored explicitly with Save. Mandatory relationships are represented by typed Create parameters. Ada reference lifetime never implicitly saves or deletes a business entity. Editable objects extend the abstract `IMO.Object_Type`, which owns the session and implements the shared `Open`, `Save`, `Delete` and `Get_Id` contract. Each object owns its typed data record and key-guarded storage hooks; the lifecycle is derived from Session and Id, without a separate state field. The familiar typed Create and list APIs are unchanged. See [DESIGN_CONTRACT.md](DESIGN_CONTRACT.md).

### List API

Load, Clear, Count, Is_Empty and native Ada element iteration. Each applicable public business package provides an editable object, a subtype of its shared Model record and a list derived from the Model's standard Ada vector, for example Building_Type, Building_Record_Type and Building_List_Type.

```ada
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Buildings; use IMO.Buildings;

procedure Main is
   Building_List : Building_List_Type;
begin
   IMO.Application.Initialize;

   Building_List.Load;

   for Building of Building_List loop
      Put_Line (To_String (Building.Name));
      Put_Line (To_String (Building.Street));
      Put_Line (To_String (Building.City));
   end loop;

   IMO.Application.Shutdown;
end Main;
```

Lists contain independent plain record snapshots using standard Ada vectors. Read their fields directly; Get_* and Set_* are methods of the separate editable objects only. Load replaces their contents; Clear and inherited vector operations never alter saved entities. Lists and extracted records remain readable after Application.Shutdown. Public record fields can be edited locally, but only the explicit Object API Save persists business changes. No custom iterator, cursor, revision or list-session mechanism is needed. Property_List.Load, Building_List.Load and Unit_List.Load return all corresponding entities. Building_List.Load (Property) and Unit_List.Load (Building) filter by a saved editable parent or a detached parent record. Core validates and filters the Database's complete lists. All entities require a nonblank name; Units require a positive area in square metres. Buildings and Units require saved parents. Parent deletion is rejected while saved children exist; parent reassignment is not supported.

## Metering

The metering module follows the same typed Object and List APIs as the property hierarchy. Building and unit meters and readings are separate entities; there is no optional or polymorphic owner ID.

| Public package | GUI | Required relationships |
|---|---|---|
| IMO.Metertypes | Zählertypen | — |
| IMO.Building_Meters | Zähler Gebäude | Building, Metertype |
| IMO.Building_Meter_Readings | Zählerstände Gebäude | Building_Meter |
| IMO.Unit_Meters | Zähler Einheiten | Unit, Metertype |
| IMO.Unit_Meter_Readings | Zählerstände Einheiten | Unit_Meter |

A Metertype has a name and a measurement unit. Examples include Gas (m³), Wasser (m³), Heizung (kWh) and Strom (kWh). These are configurable data, not enumeration literals or automatically seeded records. Create the required types before creating meters. A meter stores its number, installation date, optional removal date and info. Readings store a timestamp and an absolute meter value using decimal fixed point (Reading_Type, delta 0.0001, digits 18). Time_Type uses Ada.Calendar.Time; No_Time denotes a missing date. The GUI accepts ISO dates (YYYY-MM-DD, midnight UTC) and timestamps (YYYY-MM-DD HH:MM:SS, UTC); empty removal dates are permitted.

Core requires saved parents and metertypes, nonblank meter numbers, installation dates, nonnegative readings and at most one reading per meter per timestamp. Readings must fall inside the installation period, inclusive of its boundaries. Existing readings cannot be excluded by changing meter dates. Deleting a referenced metertype, a building/unit containing meters or a meter containing readings is rejected. Parent and metertype assignment cannot be changed after creation, and the measurement unit of a referenced metertype cannot be changed. Readings can be corrected explicitly; no consumption calculation or automatic deletion is performed.

```ada
Building_Meter.Create (Building, Water);
Building_Meter.Set_Number ("W-001");
Building_Meter.Set_Installed_At (Date);
Building_Meter.Save;

Reading.Create (Building_Meter);
Reading.Set_Date (Date);
Reading.Set_Value (123.4567);
Reading.Save;

Readings.Load (Building_Meter);
```

See `examples/meter.adb` and `tests/test_meters.adb`.

## Invoices

`IMO.Invoices` uses the same editable Object API and native List API.
Each incoming invoice belongs to exactly one saved Building.

```ada
Invoice.Create (Building);
Invoice.Set_Number ("RE-2026-001");
Invoice.Set_Date (Invoice_Date);
Invoice.Set_Supplier ("Example supplier");
Invoice.Set_Amount (123.45);
Invoice.Set_Allocatable (True);
Invoice.Save;

Invoices.Load (Building);
```

The invoice number, supplier, date and positive amount in euros are required.
The due date is optional and must not precede the invoice date; Info is optional.
`Allocatable` is a Boolean flag (default `False`) for recording whether an invoice
is eligible for allocation; it does not calculate a cost allocation.
Amounts use decimal fixed-point `Amount_Type` (delta 0.01, digits 18), stored
as exact integer cents in SQLite. Building assignment cannot change after
creation; a building with invoices cannot be deleted. Invoices are editable
records, not yet posted accounting entries. Credit notes, payments, posting
and cost allocation remain future features.

The page is **Finanzen → Rechnungen** in both navigation menus.
Building and invoice-year selectors initially show **Alle**; they can be
combined and are retained on refresh and after Save or Delete. The total
at the top right sums exactly the displayed invoice amounts in euros using
decimal fixed-point arithmetic. A new invoice preselects the filtered building.
Click **Rechnungsdatum** or **Lieferant** to sort in either direction; the
default is oldest invoice date first, and equal values have date/ID
tie-breakers. Supplier names are compared case-insensitively. Sorting
preserves the selected invoice and any unsaved editor values.
See `examples/invoice.adb` and `tests/test_invoices.adb`.

## Rental management and financial records

Six additional packages follow the same Object and List API:

| Package | Entity | German GUI |
| --- | --- | --- |
| IMO.Tenants | Tenant | Mieter |
| IMO.Leases | Lease | Mietverträge |
| IMO.Rents | Rent | Mietforderungen |
| IMO.Payments | Payment | Zahlungen |
| IMO.Deposits | Deposit | Kautionshöhe und -bestand im Mietvertrag; Bewegungen über API |
| IMO.Billing | Billing | Nebenkostenabrechnungen |

Tenant is independent; Lease connects a saved Unit and a saved Tenant. The
current model represents one tenant per lease and an exclusively rented unit.
Start and end dates are inclusive calendar dates at midnight UTC;
`No_Time` means an open-ended lease. Overlapping leases are rejected.
Ending a lease and creating a successor preserves its history.

```ada
Tenant.Create;
Tenant.Set_Last_Name ("Muster");
Tenant.Save;
Lease.Create (Unit, Tenant);
Lease.Set_Start_Date (Start_Date);
Lease.Set_Base_Rent (850.00);
Lease.Set_Service_Charges (200.00);
Lease.Save;

Rent.Create (Lease);
Rent.Set_Month (Month_Start);
Rent.Save;
Payment.Create (Lease);
Payment.Set_Date (Payment_Date);
Payment.Set_Amount (1000.00);
Payment.Save;
```

A rent draft copies the **saved** contract rates, which can be adjusted before
saving the monthly receivable. It uses the first day of a month and at most
one rent per lease/month. Later contract changes do not rewrite stored rents.
Partial-month amounts are entered explicitly. Payments are positive receipts
against a lease, not against a selected month. The lease exposes
`Get_Rent_Total`, `Get_Payment_Total`, `Get_Balance` (rent minus payments;
negative means credit) and `Get_Deposit_Balance`. These totals are also shown
when a lease is selected in the GUI.

The separate deposit navigation page is hidden. The contract still shows the agreed deposit and deposit balance. Existing movement records are retained and can be managed through the Public API.
Deposits are separate movement records (positive deposits, negative refunds);
an update or deletion must not leave the aggregate deposit balance negative.
Billing records store an explicit period within the lease, allocated costs
and actual prepayments entered by the operator. The calculated balance is
costs minus prepayments. Separate billing periods cannot overlap. Billing
does not automatically allocate invoices or meter readings, calculate
statutory cost allocations, generate monthly rents on a schedule, allocate
payments to individual receivables, or post to an accounting ledger. These
are deliberate future extensions. The records are editable, not immutable
posted accounting entries.

Run `./bin/rental` after building for a small example. See
`tests/test_rental.adb`, `tests/rental_test_data.adb` and
`tests/sqlite/test_rental_sqlite.adb`.

## Banking

`IMO.Bank_Accounts` and `IMO.Bank_Transactions` follow the typed object/list API.
The account is identified by its normalized, checksum-validated IBAN. Its
IBAN and currency cannot change while transactions exist. Deleting a bank
account with transactions is prohibited.

`IMO.Bank_Import.Import_CSV (Filename, Result)` reads the Sparkasse CSV-CAMT V8
export (17 columns, semicolon, quoted fields, Windows-1252 or UTF-8).
Create the bank account first. The importer identifies it by the source IBAN
and verifies the currency, preserves signed amounts including zero at exact
cent precision, and imports only booked rows. Pending rows are counted and
skipped. Two-digit bank dates refer to 2000–2099; unrecognized headers, malformed
rows and nonempty unsupported collector/reversal details are rejected.
The entire booked batch is atomic. Repeated exports match all stored fields
except the database ID, consuming identical occurrences one at a time; this
preserves multiplicity within an export. No unique bank transaction identifier
is provided, so partial exports containing indistinguishable transactions
cannot always be resolved automatically.

The GUI menu **Bankwesen** contains **Bankkonten**, **Kontoumsätze** (read-only
cell values, account/year filters and explicit bulk deletion), and **Umsatzimport** (file selection on native
backends or path on the local IMO host in the experimental browser frontend).
Browser file upload is not implemented by NAT. Select a transaction row and
the desired column in **Feld zum Kopieren** to select and copy its detached
cell value (Ctrl+C); local edits to that entry do not modify the bank data.
The total at the top right sums signed amounts of the visible transactions
(income minus expenses); currencies are totaled separately. It is not the
account balance. Bank transactions initially show the oldest booking date first. Click **ID**,
**Buchungstag**, **Zahlungspartner**, **Betrag**, or **Wertstellung** to sort
ascending, and click again to reverse the direction. The active heading
shows an arrow. IMO compares the typed dates and amounts, and uses
case-insensitive Unicode name ordering with booking date/ID as tie-breakers;
it clears row selection when the order changes. Account and year filters
retain the active sort order, as does leaving and reopening the page within
the same session. NAT only reports the header click. Rows with an actual linked payment are highlighted
in pale yellow, and the status line shows the number assigned in the current selection.
Deleting a payment removes its marking on refresh.
Select an unassigned booked EUR expense and click **Neue Rechnung erstellen**
to open a modal invoice form above the bank transactions. The counterparty, absolute amount,
booking date (a provisional invoice date) and purpose are prefilled; select
a building, enter the actual invoice number and review the fields before saving.
A unique optional source ID is saved with the invoice; the transaction then
appears in brown when the dialog closes after **Speichern**, without rebuilding
or changing the order of the transaction table. The **Kontoumsatz**
invoice column shows its source ID. **Abbrechen** or closing the dialog returns
to the same bank view without changing any records. Deleting the invoice
releases its source and removes the brown marking.
**Alle löschen** is disabled in the bank transactions GUI. The existing
programmatic bulk bank-deletion API still supports removing an explicitly
supplied transaction snapshot. It clears linked payments' and invoices' source references (`No_Id` / SQL NULL) in the
same write transaction, retaining all payment and invoice data, bank accounts and ID
sequences. If any record is stale or deletion fails, both the source rows
and the links are restored. Individual source deletion remains restricted.
Reimport is possible; detached payments participate in the existing
conservative manual-match rule, so review assignments after reimport. Do not
create duplicate invoices for detached expenses after reimport.

Select an unassigned positive booked EUR transaction and click **Neue Zahlung
erstellen** in **Kontoumsätze** to open a modal payment form. The booking date,
amount and purpose are prefilled. The payer IBAN and booking day suggest a lease
only when exactly one active lease matches; otherwise select it manually.
Review the fields and the lease before saving. Saving creates one payment
with the unique optional source ID, closes the dialog and highlights that
transaction in yellow without rebuilding or re-sorting the bank table.
Cancelling makes no changes. The typed `Payment.Create (Lease, Transaction)`
overload and Save validate eligibility and prevent duplicate or conflicting
source links; manual payments remain editable/deletable with no source ID.
Deleting a linked payment releases its source.

Filter the payments table by **Mietvertrag** and **Jahr** (newest year first).
Both filters initially show **Alle**. The total at the top right sums the
visible payments exactly. Payments initially show the oldest date first;
click **Datum ↑/↓** to reverse the typed date/ID order. Sorting preserves the
selected payment and unsaved editor contents; filters and sort direction are
retained on refresh. Individual edits and deletion remain available.
The old GUI batch assignment and batch deletion buttons have been removed.
The existing programmatic batch APIs remain available for compatibility,
including their conservative manual-duplicate checks and atomic deletion.
Reimport alone never creates or re-links a payment; review detached payments
before creating another payment from a reimported transaction.

```sh
./build.sh
./bin/bank tests/fixtures/bank_camt_v8.csv
```

## Planned capabilities

- Properties, buildings and usage units (initial implementation)
- Tenants and rental agreements (implemented)
- Monthly rent receivables, payments and deposit movements (implemented)
- Incoming invoices (implemented); costs (planned)
- Meters and readings (implemented); consumption calculation (planned)
- Manually recorded billing results (implemented); automatic allocation and statements (planned)
- Optional SQLite persistent backend and native desktop frontend (available with Memory or SQLite)

## Project status

The seventeen typed entities and NAT desktop frontend use the same public APIs as before. IMO.Database uses the SQLite backend from the vendored NAT.Database snapshot. MySQL, Oracle and NAT.Database Native are future work (dialect/schema and composition). The prior native IMO Memory backend and old SQL driver layer have been removed.

### Build and run

Requires GNAT, GPRbuild and the SQLite development library (for example
`libsqlite3-dev` on Debian-based distributions), even for the temporary default store.

```sh
./build.sh sqlite
./bin/property
./tests/run.sh
```

The default Application.Initialize opens a temporary SQLite :memory: database.
No server is needed; records are discarded at shutdown. Each new temporary store starts its own table-local ID sequences. Public object and list
lifecycle and the Model/Core rules are unchanged.

### Persistent SQLite

```sh
./build-sqlite.sh
./tests/run-sqlite.sh
./bin/sqlite_example demo.imo
```

```ada
IMO.Application.SQLite.Initialize ("demo.imo");
-- Normal typed business operations.
IMO.Application.Shutdown;
```

The complete initial schema is embedded, with version 17 and the existing
application ID, relational constraints and indexes. All 116 business column names match
the lowercased fields in schema.xml. Area, money and meter readings use
NAT.Database's Text_Type with exactly 2, 2 and 4 decimal places respectively (e.g.
`85.50`, `-50.25`, `12345.6789`). No floating-point conversion is used.
The domain types and the fixed-point calculations remain unchanged.
Decimal columns are simply TEXT NOT NULL: IMO.Database.Values writes and
validates canonical text, and Core enforces domain rules. External SQL must
supply quoted canonical decimal strings; SQLite no longer rejects malformed
decimal text, and IMO rejects noncanonical values when reading them.
Time values are bound and fetched through NAT.Database's typed Time_Type operations.
SQLite stores UTC timestamps with fractional seconds; No_Time remains the
1901-01-01 midnight sentinel.

Empty databases are initialized in a transaction. Close IMO before migrating
existing files (Python 3.8+). If the database is still version 9, first run:

```sh
python3 migration/sqlite/010_natdb_time.py demo.db
```

For version 10, run:

```sh
python3 migration/sqlite/011_decimal_text.py demo.db
```

The latter creates `demo.db.v10.bak`, preserves identities, relationships,
timestamps and exact decimal values, and changes the schema to version 11 in
one transaction. For version 11, run:

```sh
python3 migration/sqlite/012_field_names.py demo.db
```

This migration creates `demo.db.v11.bak` and renames 14 columns without
converting or rewriting data. It requires SQLite 3.25 or newer. For version 12, run:

```sh
python3 migration/sqlite/013_table_ids.py demo.db
```

This creates `demo.db.v12.bak`, preserves all existing IDs, values and
relationships, and replaces the IMO-wide identity counter with native SQLite
AUTOINCREMENT on all fifteen tables. Each table starts from at least the old
global high-water mark, then advances independently. For version 13, run:

```sh
python3 migration/sqlite/014_decimal_constraints.py demo.db
```

This creates `demo.db.v13.bak` and removes the thirteen verbose decimal
CHECK expressions in nine tables, without changing any stored data, IDs,
identity sequences, column types, foreign keys, indexes or other constraints.
For version 14, run:

```sh
python3 migration/sqlite/015_bank.py demo.db
```

This creates `demo.db.v14.bak` and adds the banking tables without altering
existing rows or identity sequences. For version 15, run:

```sh
python3 migration/sqlite/016_payment_bank_transaction.py demo.db
```

This adds the optional unique source reference to payments and creates
`demo.db.v15.bak`. Existing payments remain manual (NULL source).
For version 16, run:

```sh
python3 migration/sqlite/017_invoice_bank_transaction.py demo.db
```

This adds the optional unique source reference to invoices and creates
`demo.db.v16.bak`. Existing invoice values and IDs are unchanged.
All migration scripts refuse to overwrite backups. Keep the backups
until the new executable and your data have been verified. See
[migration/README.md](migration/README.md). There is no automatic migration
at application startup.

Database lists remain ordered by ID; totals and business comparisons use Ada
fixed-point arithmetic. For direct SQLite numeric ordering, use
`CAST(replace(amount, '.', '') AS INTEGER)` (scaled cents), not text ordering
or REAL. SQL integer SUM is exact within the signed 64-bit accumulator range.

Writes commit before returning, rollback on failure and use database-generated IDs per table. Direct SQL inserts may omit id;
SQLite allocates it automatically. Direct SQL bypasses Core business rules.
Automatic IDs of committed, deleted rows are not reused within the same
database; explicitly supplied IDs can override this. One active context and owning Ada task are supported.
No public multi-entity transaction API or concurrent writers are claimed.

The SQLite test runner requires Python 3.8+ for the SQL schema and migration tests. These can also be run separately: `python3 tests/sqlite/test_initial_schema.py` and `python3 tests/sqlite/test_time_migration.py` and `python3 tests/sqlite/test_decimal_migration.py` and `python3 tests/sqlite/test_field_names_migration.py` and `python3 tests/sqlite/test_table_ids_migration.py` and `python3 tests/sqlite/test_decimal_constraints_migration.py`.

Run the default, SQLite and GUI suites in both assertion modes after changing
NAT or IMO. The modular NAT integration passed all three suites with GNAT
14.2.0, including the historical migrations and persistent reopen.

### Optional NAT frontend

The frontend in `src/gui` uses only the public NAT.GUI and IMO APIs, with desktop or browser backends selected at build time.
The `IMO.GUI` package is a namespace. `IMO.GUI.Main` exposes only `Run` and owns the window and navigation; child page packages `Overview`, `Properties`, `Buildings`, `Units` and the five metering pages, `Invoices`, `Tenants`, `Leases`, `Rents`, `Payments`, `Deposits` and `Billing` implement the individual pages.
Shared presentation and controls live under `src/gui/components` in the
`IMO.GUI.Components` namespace. `GUI_Main` (temporary SQLite) and `GUI_SQLite_Main` (SQLite) initialize and shut down IMO around the same `IMO.GUI.Main.Run (Storage_Status)` call. The shell receives only the status text and has no storage selection or lifecycle logic. Each page owns its own list snapshots and editor state.
`IMO.GUI.Components.Utils` contains shared presentation types and general string conversions,
and `IMO.GUI.Components.Dialog` confirmation dialogs bound to the shell's window. The
reusable GUI controls are `IMO.GUI.Components.Field` (labelled text input and field errors),
`IMO.GUI.Components.Selector` (labelled selection mapped to business IDs, never row
indices), `IMO.GUI.Components.Table` (shared selection/activation handler) and
`IMO.GUI.Components.Editor` (standard layout and action workflow). Pages retain their own
typed list snapshots, Save/Delete routines, and entity-specific validation,
formatting and parsing. All business operations still use IMO's Public API.
It provides an ADX-style desktop shell with a navy header, grouped sidebar
navigation, native menus, a live overview with four metrics and a unit table.
All entity pages, including the five under Verbrauchserfassung, have tables and an inline editor below the table for creating, editing and deleting
records. Clicking a row loads its fields; + Neu resets the editor. Creating a child requires selecting a saved parent; an existing
child's parent cannot be reassigned. Failed saves keep the entered values,
and deletion requires confirmation. All business validation remains in IMO.
The Mietforderungen page can display all rents or filter by a saved lease and/or year.
The total at the top right sums the displayed base rent and service charges.
Both filters are retained on refresh while their values exist; the lease filter
preselects the lease for new rents. Years are derived from recorded rent months.
Both Zählerstände Gebäude and Zählerstände Einheiten similarly filter by meter and
recorded year; validation still considers readings outside the current filter.

The default GUI uses temporary SQLite (no persistence between restarts).
The `IMO_STORAGE` GPR scenario (`memory` or `sqlite`) selects temporary or
persistent SQLite, independently of `NAT_BACKEND` (`gtk`, `wxwidgets`,
`win32` or `mock`). Both modes link SQLite through NAT.Database. The default
application and tests depend only on NAT.Database, not NAT.GUI, NAT.Net or NAT.Web.

NAT is included as a full source snapshot under `vendor/nat` at upstream
commit `bf435367aa24566ab710878c24a10fccddca6322` (main, modular toolkit), without local patches. No separate checkout, submodule, `NAT_DIR` or external
`GPR_PROJECT_PATH` is needed. See [vendor/README.md](vendor/README.md) for
provenance and update policy. Native GTK or wxWidgets system libraries are
still required for the corresponding real GUI backend.

Build using GTK 3 (requires GNAT, GPRbuild, pkg-config and GTK 3 development libraries):

```sh
./build-gui.sh
./bin/imo_gui
```

For wxWidgets (requires wx-config and wxWidgets development libraries):

```sh
./build-gui.sh wxwidgets
./bin/imo_gui
```

For persistent SQLite storage, install the SQLite development library
(e.g. `libsqlite3-dev` on Debian-based Linux), then choose either GTK or wxWidgets:

```sh
./build-gui.sh gtk sqlite
./bin/imo_gui_sqlite
# Alternatively:
./build-gui.sh wxwidgets sqlite
./bin/imo_gui_sqlite
```

The persistent SQLite GUI always opens `demo.db` in the current working
directory; start it from the repository root to use the existing file.
No filename is required. The former explicit `demo.db` argument remains
accepted for compatibility, but other filenames are rejected. If the file
does not exist, the initial schema creates it. The footer displays `demo.db`
and open errors do not fall back to Memory. Changes are persisted when the
existing Save/Delete operations succeed. Close and reopen from the same directory
to continue editing.
Do not start concurrent writers; back up the database while the application
is closed. Local database and SQLite sidecar files are ignored by Git.
The temporary and persistent SQLite binaries and object directories remain separate.

For the experimental browser backend (GNAT, GPRbuild and SQLite development
library; no GTK or wxWidgets required):

```sh
./build-gui.sh web sqlite
./bin/imo_gui_sqlite
# Or use a temporary in-memory SQLite database:
./build-gui.sh web memory
./bin/imo_gui
```

Open http://127.0.0.1:8088/ in a browser. The browser build uses the same
GUI source and storage entry points as the desktop build, selected through
`gui_web.gpr`. It links NAT.Web and NAT.Net only in this configuration.
The executable names are shared with the desktop builds; rebuilding for
another backend replaces the corresponding executable, while object
directories remain separate. The browser adapter is a loopback-only,
single-user experiment, not an authenticated or TLS-enabled Internet
server. Standard confirmation dialogs appear over the dimmed, inactive
application and support explicit cancel (including Escape) and accept,
including deletion through the existing IMO business API. Custom modal forms use the same inactive background and isolated event loop.
Native file dialogs are not implemented.
Use the browser's **NAT Web beenden** button to shut down normally.
Refreshing the page does not repeat the last submitted event; older tabs
and replayed forms are rejected without dispatch and show the current view.

Run `./tests/run-gui-web.sh` to build both storage modes and test actual
HTTP navigation, safe refresh and replay, unselected selectors, invalid request diagnostics, saving, modal confirmation and replay protection, reopening and shutdown using temporary data
(Python 3 required; port 8088 must be free).
For GNAT Studio, open `gui.gpr` and choose the
`IMO_STORAGE` and `NAT_BACKEND` scenarios, or open `gui_web.gpr` and choose `IMO_STORAGE` for the browser.

On Windows, the GUI uses wxWidgets (wxMSW) with MSYS2 UCRT64. From
PowerShell in the repository root:

```powershell
.\build_windows.bat
.\bin\imo_gui.exe
```

The launcher uses the existing NAT2 setup when available:
`%USERPROFILE%\immobilienverwaltung\obj\buildtools\win\ucrt64\bin`.
If the compiler is installed elsewhere, set `NAT_TOOLCHAIN` to its bin
directory or make GNAT/GPRbuild available on PATH.
MSYS2 is expected at `C:\msys64` (override with `MSYS2_ROOT`).
Install compatible GNAT/GPRbuild and the MSYS2 UCRT64 packages
`mingw-w64-ucrt-x86_64-wxwidgets3.2-msw` and
`mingw-w64-ucrt-x86_64-binutils` and `mingw-w64-ucrt-x86_64-sqlite3`. The build script supports
`WX_CONFIG` (default `/ucrt64/bin/wx-config`) and optional preconfigured
`NAT_WX_CXXFLAGS` / `NAT_WX_LIBS`. It converts MSYS include/library
paths to Windows paths and links a Windows GUI executable (`-mwindows`).
After linking, `deploy_windows.sh` recursively collects imported non-system
runtime DLLs next to `bin/imo_gui.exe`, so the executable can be started without
adding wxWidgets DLLs to PATH. No GTK installation is required for wxMSW.

For the persistent SQLite wxMSW build, run from PowerShell:

```powershell
.\build_windows.bat -XIMO_STORAGE=sqlite
.\bin\imo_gui_sqlite.exe
```

The script selects the SQLite executable for dependency collection and keeps
a console for startup diagnostics. This new Windows SQLite combination
requires verification on a Windows machine.

### Native Windows GUI

The bundled Ada-only Win32 adapter can be selected for the IMO GUI.
The application and every entity page use the same public NAT API as GTK
and wxWidgets. This build keeps a separate executable and console diagnostics. From the repository root in PowerShell:

```powershell
.\build_win32.bat -largs "-LC:\msys64\ucrt64\lib"
$env:Path = "C:\msys64\ucrt64\bin;$env:Path"
.\bin\imo_gui_win32.exe
```

For the optional SQLite Win32 configuration, the same GPR scenario is
available. With the MSYS2 UCRT64 SQLite package installed, a developer build
using the default MSYS2 path can be started as follows (adjust the library
and DLL paths if MSYS2 is installed elsewhere):

```powershell
.\build_win32.bat -XIMO_STORAGE=sqlite -largs "-LC:\msys64\ucrt64\lib"
$env:Path = "C:\msys64\ucrt64\bin;$env:Path"
.\bin\imo_gui_win32_sqlite.exe
```

This optional Win32 SQLite build has not yet been verified or packaged for
standalone distribution. The temporary and persistent SQLite build targets remain separate.

The previous vendored IMO/Win32 build was confirmed running on Windows.
The current upstream NAT snapshot adds native tabs, file/directory selection
and modal dialogs. It supports box/grid layout, minimum sizes, basic native
font and colour styling, table selection, system menus and redraw batching.
The IMO GUI uses only portable NAT operations: left text alignment, colours,
minimum sizes, layout and native menus. Local GTK CSS and custom menu placement
have been removed. Native theme details, menu position and table selection
appearance can differ across platforms. The updated IMO integration requires
fresh builds, component tests and visual verification on Linux and Windows.

For the standalone NAT preview:

```powershell
.\vendor\nat\build-win32.bat
.\vendor\nat\bin\win32\win32_preview.exe
.\vendor\nat\tests\run-win32.bat
```

See [vendor/README.md](vendor/README.md) for the snapshot provenance and native backend verification status.

The mock backend can be used to compile without native GUI libraries:

```sh
./build-gui.sh mock
```

A separate mock-backend smoke test exercises the field/selector components,
identity mapping, and rebuilding and refreshing the overview and all populated entity pages and the banking import page.
It does not run the native desktop event loop.

```sh
./build-gui.sh mock test_gui_components.adb
./bin/test_gui_components
```

Run the same page tests over temporary and persistent SQLite, including reopen and
persistence checks, with assertions enabled and disabled:

```sh
./tests/run-gui.sh
```

This requires the SQLite development library, but no native GUI libraries.
The script uses fresh temporary databases and removes them on exit. Both
assertion modes passed with NAT's Mock backend. Both GTK storage targets
compiled and linked; a native desktop interaction test requires a display.

Manual desktop smoke test: create a property, create a building using that
property, create a unit using that building, edit each record, verify a
blank name and invalid area are rejected, navigate back to the overview and
verify the counts, total area and unit table, reset an edit using + Neu, reject deleting
a parent with saved children, then delete the unit, building and property.
Also create a Zählertyp, a building meter and a unit meter, and enter a reading for each. Check the table selections, red field-level validation, date/number input and restricted deletion. Confirm restarting the Memory application starts empty, and restarting the SQLite application from the same directory restores the saved entities.

## Documentation

- [DESIGN.md](DESIGN.md) — architecture, object model, dependency rules and evolution.
- [AGENTS.md](AGENTS.md) — development and architectural conventions.

Related project: [NAT](https://github.com/adxflow/nat) (Native Ada Application Toolkit), the modular toolkit included under `vendor/nat`, providing database and optional GUI modules.
