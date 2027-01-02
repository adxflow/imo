# IMO — Immobilienverwaltung

> Simple by design. Safe by construction. Built to last.

## 1. Design philosophy

IMO is an independent, native Ada application for property management. Its public API is the application from the developer's perspective. The Model defines shared business data. The Core implements the business rules. Database stores typed records via NAT.Database. The Frontend is optional.

Use Ada's language features rather than inventing framework mechanisms. Prefer strong typing, explicit ownership, composition, compile-time guarantees and meaningful contracts. Introduce abstractions only for concrete requirements.

The architecture follows the same principles as NAT (Native Ada Application Toolkit) and is intended to provide a consistent model for other independent ADX applications, such as WAWI (Warenwirtschaft). A shared architectural vocabulary does not require a shared application framework.

## 2. Architecture

| Area | Design goal | Responsibility |
| --- | --- | --- |
| Public | Simplicity | Typed application API and business objects |
| Model | Independence | Shared value types, plain records and vector instances |
| Core | Correctness | Business rules, identity, relationships, validation and transaction coordination |
| Database | Persistence | Typed table packages using NAT.Database |
| Frontend | Usability | Optional interaction with users or external systems |

```text
        GUI / CLI / REST
               |
            Public
               |
              Core
               |
         IMO.Database
       (selected body)
               |
         NAT.Database.Backend
               |
         Selected (SQLite)
    Public, Core, Database
               |
             Model
```

Public bodies use Core services; Core uses typed Database child packages. Database uses the shared Model and NAT.Database, not Core or public business packages. Frontends use only Public. Model remains independent of storage and initialization. NAT.Database is the only technical database abstraction; the selected IMO.Database body encapsulates application-specific dialect and connection composition; the default application imports only NAT.Database, is independent of GUI, Net, Web and database servers, and currently requires SQLite, including for temporary storage.

## 3. Source and package organization

Target structure, to be created incrementally as required:

```text
imo/
├── src/
│   ├── public/
│   │   ├── imo.ads
│   │   ├── imo-application.ads
│   │   ├── imo-types.ads
│   │   └── ...
│   ├── model/
│   │   ├── imo-model.ads
│   │   ├── imo-model-types.ads
│   │   ├── imo-model-properties.ads
│   │   ├── imo-model-buildings.ads
│   │   └── imo-model-units.ads
│   ├── core/
│   │   ├── imo-core.ads / adb
│   │   ├── imo-core-properties.ads / adb
│   │   ├── imo-core-buildings.ads / adb
│   │   └── imo-core-units.ads / adb
│   ├── database/
│   │   ├── imo-database.ads
│   │   ├── imo-database-<entity>.ads / adb (seventeen tables)
│   │   ├── imo-database-storage.ads / adb
│   │   ├── imo-database-values.ads / adb
│   │   └── sqlite/
│   │       ├── imo-database.adb
│   │       └── imo-application-sqlite.ads / adb
│   └── gui/
│       ├── imo-gui.ads
│       ├── imo-gui-main.ads / adb
│       ├── imo-gui-<page>.ads / adb
│       ├── components/
│       │   ├── imo-gui-components.ads
│       │   └── imo-gui-components-<component>.ads / adb
│       └── icons/
├── vendor/
│   └── nat/
├── examples/
├── tests/
├── migration/ (explicit SQLite migration and historical SQL)
├── imo.gpr
├── imo_sqlite.gpr
├── gui.gpr
├── gui_web.gpr
├── gui_main.adb
├── gui_sqlite_main.adb
├── build-gui.sh
├── DESIGN.md
├── AGENTS.md
└── README.md
```

The Public API uses direct child packages of IMO, not an additional Domain or Public namespace. Model, Core and Database are identifiable implementation areas. The optional desktop and browser GUI lives under src/gui in the IMO.GUI namespace, excluded from the default IMO build. Separate build projects or explicit source selection must prevent optional dependencies from entering the default build. Keep NAT.Database independently testable. Do not create placeholder packages purely to match this tree.

### Model — Independence

IMO.Model is the application-owned data model. IMO.Model.Types defines common value types; each business child package defines a single plain untagged record and a standard Ada vector instance. It has no application session, object handles, validation of persisted entities, backend selection, storage operations or frontend dependencies. The Model can be used without initializing IMO.Application.

Public business packages expose the same record type through an Ada subtype declaration and the same vector package and record equality operator through renamings. IMO.Types is a library package renaming of IMO.Model.Types. No copies, conversions between duplicate record types or new vector instantiations are needed. Model records have no business methods; ordinary fields are read directly. Only the editable public objects expose Get_* and Set_* methods; list elements are plain records. Business rules remain in Core.

### Planned public packages

- IMO.Application, IMO.Types
- IMO.Properties, IMO.Buildings, IMO.Units, IMO.Tenants, IMO.Leases
- IMO.Rents, IMO.Payments, IMO.Invoices, IMO.Expenses
- IMO.Metertypes, IMO.Building_Meters, IMO.Building_Meter_Readings, IMO.Unit_Meters, IMO.Unit_Meter_Readings
- IMO.Bank_Accounts, IMO.Bank_Transactions, IMO.Bank_Import
- IMO.Consumption, IMO.Service_Charge_Statements (planned)

Names and individual operations are provisional until their requirements are established. Use English business terms and consistent English operation names; Ada source identifiers should use ASCII spelling. German labels belong in the optional frontend. User-facing text supports UTF-8.

## 4. Public — Simplicity

Design the public usage first. Keep specifications authoritative and hide internal representations in private types. A typical application should read naturally, like NAT.

Initial three-level Public API:

```ada
with IMO.Application;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Example is
   Property : Property_Type;
   Building : Building_Type;
   Unit     : Unit_Type;
begin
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
   Unit.Save;

   IMO.Application.Shutdown;
end Example;
```

Prefer meaningful operations, distinct entity types and a common identifier type, and prefixed notation. Use Initialize, Is_Initialized and Shutdown for the application context; Create, Open, Save, Delete, Get_*, Set_*, Add_*, Remove_*, Is_* and Has_* for business objects where appropriate. There is no public entity Close operation. Use the approved shallow Object_Type base only for shared editable-object lifecycle. Do not introduce dynamic property maps, generic CRUD managers or SQL-oriented APIs for ordinary clients.

The public API may expose stable business identifiers and detached record values needed by clients. It must not expose SQL statements, database handles, native GUI handles or the backend's live storage. Standard Ada containers of detached records are intentionally part of the list API.

### Object API

The approved first contract-driven migration replaces the private Public CRUD generic with one abstract tagged limited private base in `IMO`. All seventeen editable types inherit the concrete Open, Save, Delete and Get_Id operations; key-guarded overriding hooks forward to their existing entity-specific Core operations. Typed Create remains in each business package. The private root Prepare_Bind helper checks that the object is unbound and obtains the current session for Create and Open. The base owns Session, while each entity's Data.Id remains the single source of identity. The class-wide invariant describes structural consistency rather than database existence. Current-session checks and business validation remain mandatory in executable code, including when assertions are disabled. The new state observers distinguish unbound, current and assigned identity without accessing storage; Is_Saved does not promise that a different handle has not deleted the record. See [DESIGN_CONTRACT.md](DESIGN_CONTRACT.md) for scope, contracts and migration verification.

The three common public concepts are Application, Object and List. Each public business package exposes the shared plain Model record, a private editable object that contains this record, and a list derived from the Model's standard Ada vector of the same record. Do not duplicate storage and public data record types. Public specifications depend only on standard Ada, Model and relevant public business package specifications; public bodies depend on Core. Backend contract specifications depend directly on Model rather than public business packages. Each editable object extends IMO.Object_Type. There is no custom collection framework.

Use the following standard Object API, with business-specific parameters and properties:

| Operation | Meaning |
| --- | --- |
| Create | Prepare a new editable object without inserting a record |
| Open | Load an existing entity by its typed identity |
| Save | Validate and insert or update the entity |
| Delete | Explicitly delete an existing entity if business rules permit |
| Get_* | Read typed properties |
| Set_* | Change editable properties |

Express mandatory business relationships as typed parameters on Create. Use Save for both insertion and update; do not require a separate Update operation. State transitions and lifetime rules are defined in section 5.

### List API

Use a distinct object type for a collection of each relevant business entity, in the same public package:

| Package | Object | Record | List |
| --- | --- | --- | --- |
| IMO.Properties | Property_Type | Property_Record_Type | Property_List_Type |
| IMO.Buildings | Building_Type | Building_Record_Type | Building_List_Type |
| IMO.Units | Unit_Type | Unit_Record_Type | Unit_List_Type |
| IMO.Metertypes | Metertype_Type | Metertype_Record_Type | Metertype_List_Type |
| IMO.Building_Meters | Building_Meter_Type | Building_Meter_Record_Type | Building_Meter_List_Type |
| IMO.Building_Meter_Readings | Building_Meter_Reading_Type | Building_Meter_Reading_Record_Type | Building_Meter_Reading_List_Type |
| IMO.Unit_Meters | Unit_Meter_Type | Unit_Meter_Record_Type | Unit_Meter_List_Type |
| IMO.Unit_Meter_Readings | Unit_Meter_Reading_Type | Unit_Meter_Reading_Record_Type | Unit_Meter_Reading_List_Type |
| IMO.Tenants (planned) | Tenant_Type | Tenant_Record_Type | Tenant_List_Type |
| WAWI.Artikel | Artikel_Type | Artikel_Record_Type | Artikel_List_Type |
| WAWI.Kunden | Kunde_Type | Kunde_Record_Type | Kunde_List_Type |

Standard list operations:

| Operation | Meaning |
| --- | --- |
| Load | Load a current snapshot, replacing previous contents on success |
| Clear | Empty the list only; never delete business entities |
| Count | Return the number of elements |
| Is_Empty | Return whether Count is zero |

A newly declared list is empty. Load retrieves data through the application context and the typed backend contract. A failed Load must not expose a partially loaded list. Support typed filters where justified, for example Building_List.Load (Property) and Unit_List.Load (Building) for children of a saved parent, alongside an unfiltered Load for all records. The list is a snapshot, not a live synchronization mechanism.

Support native Ada element iteration through `for ... of`. The reference usage is:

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

List elements are independent, copyable record values (e.g. Building_Record_Type) with public fields such as Id and Name, rather than object methods. Record fields are public; changing a detached record or a list element changes that local snapshot only and never writes to the application. A record owns its snapshot data, has no session or active storage reference, and reading its fields requires no initialized application. A record is not a live entity handle. Use a separate editable object opened by identity to make and save changes. Required relationship-based queries must accept the appropriate typed identity or record, with Core validation of the current target entity and store. A detached record alone does not establish that its identity is valid in a different store. For example, when iterating over Property_List or Building_List, the client can load the child list using the current detached parent record without first constructing an editable parent.

Instantiate Ada.Containers.Vectors once per record type in Model. Derive the corresponding list type directly from its vector type, using a null record extension. Inherit Clear, Is_Empty and native Ada iteration; implement Load and Count only (plus typed filter overloads where needed). The inherited vector operations are intentionally available, but operate only on detached record snapshots. Do not require manual indices or cursor manipulation for ordinary use. Do not implement custom cursors, list revisions, iterators or a generic public collection framework.

Lists do not own business entities. Clear, Load, local vector edits and finalization never delete or implicitly save them. Lists and extracted records can be read after Shutdown and subsequent Initialize; only Load and operations involving current business storage require an initialized application. Use standard Ada container cursor validity and tampering rules. Load first obtains a complete temporary snapshot, then moves it into the target vector.

## 5. Core — Correctness

The root IMO.Core owns the application context, typed Database access and shared validation such as Validate_Name. Entity-specific business operations belong to matching private descendants of IMO.Core, including the five metering entities. Public bodies call these typed packages; public specifications and the backend contract remain unchanged. Child business rules validate their saved parents through the parent entity package. IMO.Core.Metering shares the common meter field, reading value and inclusive installation-period checks, while all owner-specific relationship and deletion rules stay in their typed Core packages. Parent deletion guards inspect the typed backend snapshot directly in Core, so the business package dependency direction stays acyclic (Units → Buildings → Properties). No additional service or repository abstraction is introduced.

### Application context

The Public API exposes one explicitly initialized default application context. A client does not need to declare or pass an Application_Type to each entity. The application context holds the selected backend and coordinates storage access, identity, configuration and transactions.

```ada
package IMO.Application is
   procedure Initialize;
   function Is_Initialized return Boolean;
   procedure Shutdown;
end IMO.Application;
```

The initial Property, Building and Unit implementation provides this API. Initialize selects Memory by default; Shutdown ends the session and releases application-owned resources. There is no implicit initialization during entity operations. Business operations requiring an application context must reject calls before initialization and after shutdown. The implementation rejects repeated initialization, makes Shutdown idempotent and invalidates earlier editable entity handles across sessions for storage access. It checks the owning task on storage operations; concurrent calls are not supported. Explicit transactions remain future work.

Initially support one active context per process. Keep context ownership and storage access encapsulated so a distinct internal Application_Type or multiple contexts can be introduced if justified; do not promise a multi-instance public API or add a general context manager prematurely. Concrete backend selection belongs at the composition boundary. The owner-task policy applies to the default context.

### Business object identity and lifetime

Each saved entity has an identity scoped to its relevant entity type and store. An entity and its Ada reference are separate concepts. Use tagged limited private types for stateful handles where identity, ownership and non-copyability are meaningful. Use ordinary value types for amounts, dates and addresses where appropriate. Use the common identifier type IMO_Identity.Id_Type (re-exported as IMO.Id_Type, IMO.Model.Types.Id_Type and IMO.Types.Id_Type) for all business IDs, with a value of zero (No_Id) reserved for an unassigned identity. Use Id_Type directly in all Model records, Public signatures and storage operations, without entity-specific ID subtypes. Different entity IDs are assignment-compatible; typed business objects, entity-specific operations and Core validation enforce relationship correctness. Each entity Model package depends on the shared Model.Types, not on other entity Model packages. A universal ID type does not imply globally unique numeric IDs across entity types or stores. Do not use a physical database row position, memory address or GUI selection as business identity.

Use only the session identifier and the local record identity to express object lifecycle. There is no separate stored state field or State_Type enumeration:

| Session | Data.Id | Derived state |
| --- | --- | --- |
| No_Session | No_Id | Unbound |
| Current session | No_Id | New_Object |
| Current session | Nonzero | Existing |
| Previous session | Any | Stale |

The application must be initialized and the session must belong to the calling context before identity or storage operations are accepted. A successful backend insertion assigns a nonzero identity to the supplied record; an update preserves its identity. A successful Open loads the requested nonzero identity. Thus Save requires no separate state transition assignment.

| Operation | Prior state | Resulting state |
| --- | --- | --- |
| Create | Unbound | New_Object |
| Open | Unbound | Existing |
| Save | New_Object | Existing |
| Save | Existing | Existing |
| Delete | Existing | Unbound |

An ordinary newly declared object starts Unbound. Create prepares a new editable object with default values without inserting a record. Open loads an existing record by its typed identity. Simple non-identity getters and setters operate only on local record values; they do not call the application. Create or Open replaces any previous draft data. The editable object's Get_Id, Save and Delete require a bound object and the current application session; Save validates and inserts a new object or updates an existing object. Delete explicitly removes an existing entity only when business rules permit it. The table describes successful operations; failures must not falsely advance the state. If an explicit transaction exists, these transitions must respect its commit and rollback semantics.

Initially require Unbound for Create and Open; a fresh Ada object can be used to edit another entity. Do not add a Reset, Close or disposal API unless an actual use case requires it. Required attributes may be validated at Save rather than on every intermediate setter.

A saved entity outlives its Ada reference. Leaving scope or finalizing the Ada object must never implicitly save edits or delete the entity. Finalize, if needed, is an internal Ada resource-management operation only. A saved Memory entity survives reference lifetime but does not provide durability across Shutdown; persistent backends provide durable storage according to their contract.

Reject storage operations and identity access through stale editable handles after Shutdown or a subsequent Initialize, and reject invalid relationships against the current store. Keep only a small session identifier on editable objects, not on detached records or lists. No implicit cascading deletion merely because Ada objects have parent-child references. Exact identifier representation, resource ownership, stale-reference detection and concurrency semantics must be defined and tested before exposing a stable implementation.

### Business relationships

The application owns the business context, not a GUI-style destruction tree.

```text
Application
├── Property
│   └── Building
│       ├── Invoice
│       ├── Building_Meter
│       │   └── Building_Meter_Reading
│       └── Unit
│           ├── Unit_Meter
│           │   └── Unit_Meter_Reading
│           └── Lease ── Tenant
│               ├── Rent
│               ├── Payment
│               ├── Deposit
│               └── Billing
├── Metertype   ── referenced by both meter entities
├── Tenant      ── independent person
├── Expense (planned)
└── Consumption / Service Charge Statement (planned)
```

A Property is an economic/administrative management object (Liegenschaft), not necessarily one cadastral parcel. A Property can be undeveloped or contain multiple Buildings. Every Building belongs to exactly one Property; every Unit belongs to exactly one Building. A Building can have zero or more Units. Unit covers apartments, commercial spaces and other managed usage units. Tenant and Lease are separate concepts; a Tenant is independent of any specific Unit.

Express mandatory relationships through typed parameters on Create:

```ada
Property.Create;
Building.Create (Property);
Unit.Create (Building);
```

There are no parameterless Building.Create or Unit.Create operations. Store Property_Id on Building and Building_Id on Unit. Parent identities have no public setter. Core validates saved parent identity and active context at Create and Save, and rejects changing a stored record's parent. A Property containing saved Buildings cannot be deleted; a Building containing saved Units cannot be deleted. No implicit cascade is performed. A pending unsaved child does not prevent parent deletion, but must be rejected when later saved.

The Ada type system enforces the presence and type of the parent argument; Core additionally verifies saved identity. The child's lifetime is not tied to the scope of its parent's reference. Lease.Create (Unit, Tenant) uses the same typed relationship pattern. Model relationships through typed references, not forced inheritance.

### Metering

Use five separate Model records and Public/Core packages: Metertypes, Building_Meters, Building_Meter_Readings, Unit_Meters and Unit_Meter_Readings. Building_Meter stores Building_Id and Metertype_Id; Unit_Meter stores Unit_Id and Metertype_Id. Readings store the corresponding required meter ID, Date and Value. Do not encode the owner's type through a zero or nullable foreign key. Future databases can map these records directly to separate tables and mandatory foreign keys.

Typed Create requires the saved building/unit and metertype for meters, and the matching saved meter for each reading. All retain immutable parent/type assignments. Use the same universal Id_Type, native list snapshots and four storage operations per entity. Core validates and filters the backend snapshots. Parent deletion checks directly inspect dependent records to keep child-to-parent Core dependencies acyclic.

Metertypes are configurable (Name, Unit). Meter fields are Number, Installed_At, Removed_At (optional) and Info. Dates use the shared Time_Type derived from Ada.Calendar.Time with No_Time for absent dates; the GUI uses UTC ISO date/time input. Reading_Type is decimal fixed-point, delta 0.0001, digits 18; the value is the absolute reading in the metertype's measurement unit. Require nonblank names, measurement units and meter numbers, an installation date, an optional removal date no earlier than installation, and nonnegative readings at unique timestamps within the inclusive installation period. Do not permit a date edit to exclude saved readings. Restrict deletion of referenced types, owners and meters; do not cascade. The unit of a referenced metertype is immutable to avoid reinterpreting historical readings. Consumption, rollover, allocation and billing remain separate future use cases.

### Invoices

Use IMO.Invoices, IMO.Model.Invoices and IMO.Core.Invoices with the existing
object lifecycle contract, typed vector snapshots and generic backend storage.
Each incoming Invoice requires one saved Building at Create and Save. Its
Building_Id is immutable and restricts parent deletion. Number and Supplier
are nonblank, Date is required, Due_Date is optional (No_Time) and cannot
precede Date, and Amount must be positive. Info is optional. Amount_Type
is decimal fixed-point with delta 0.01 and digits 18; the amount is expressed
in euros and persisted in exact integer cents. No invoice-number uniqueness
rule is imposed because suppliers may reuse number sequences. Credit notes,
posting, accounting allocations and payments are separate future requirements.
The optional GUI exposes the invoice page under Finanzen.

### Rental management

Tenant has independent personal/contact/bank fields; a nonblank last name is
required. Lease references one saved Unit and one saved Tenant, both immutable
after creation. This initial model covers exclusive use, one tenant per lease,
and inclusive calendar dates (UTC midnight), with No_Time for an unbounded
end. Core rejects overlaps on the same unit and invalid date changes that
exclude stored rent or billing periods. Tenant and Unit deletion is restricted
while a lease references them. A completed lease is retained rather than
replaced with the next tenant. Rent/charge/deposit agreements are nonnegative
decimal fixed-point values.

Rent stores the lease identity, first day of the month, base rent and service
charges at the time of creation, and Info. A draft copies rates from the
persisted contract; one receivable per lease/month, with immutable month.
Partial-month values can be entered directly. Contract updates do not alter
previous rent rows. Payment records a dated positive receipt, reference and
Info for a lease. Lease totals represent all recorded rent receivables less
rent receipts (negative balance is credit); not payment allocation by due
date. Deposit records signed movements and rejects updates or deletion
that make the aggregate balance negative. Deposit agreements and movements
do not affect the rental balance.

Billing is a manually supplied result for a nonoverlapping period wholly
within a lease, with Costs and Prepayments nonnegative and balance equal to
Costs minus Prepayments. Do not equate expected prepayments with actually
received payments. Automatic generation, allocation by consumption/area,
co-tenancy, historical rate schedules, credit corrections, posting and
a financial ledger remain future use cases. Financial rows are not posted
or immutable in this initial CRUD slice. A lease containing financial records
cannot be deleted. All six entities follow the existing Core and Backend
pattern with independent model records and native vectors.

### Business rules and calculations

Core is the authoritative place for validation, acceptable state transitions, relationship checks, billing calculations and domain-level transaction decisions. Frontends and concrete backends must not contain alternative implementations of these rules. Database constraints may provide additional protection but cannot replace Core validation.

Use decimal fixed-point types for monetary values and suitable exact representations for quantities. Specify units, precision, rounding and date/period rules before implementing financial calculations. Accounting and billing must be reproducible, and posted historical records must not be silently rewritten.

### Transactions

Business operations affecting multiple entities must be atomic. Expose explicit transaction support when justified, with consistent behavior for Memory and persistent backends. A failed operation must not leave partially committed state. Define transaction ownership, isolation, nesting policy, visibility of pending changes and error handling before exposing transaction methods. Save is an entity-level operation; when part of an explicit transaction, it must not independently commit that transaction. Rollback must restore the logical state and define the validity of affected handles.

Prefer one application owner task initially. Concurrent mutation or multi-user access is not assumed safe until an explicit concurrency contract and tests exist.

## 6. Database — Persistence

The agreed NAT.Database integration replaces the old IMO.Backend contract, Memory, SQL and SQL_Drivers. The internal IMO.Database specification has a compile-time selected body that owns the task/application context and the single selected NAT.Database connection directly. It validates or creates the schema before publishing a ready connection, and encapsulates the default location, dialect-specific generated ID retrieval and write start. There is no separate driver wrapper. All other statement and transaction operations use NAT.Database directly, without a duplicated wrapper. Each table has one singular child package, for example IMO.Database.Invoice, with Save, Get, Delete and Get_List using the existing Model record and vector. Core owns all business validation and filters detached list snapshots. No new public storage abstractions or generic CRUD API are exposed.

The private Storage generic shares transactional CRUD and retrieves database-generated identities; the private Values package preserves canonical fixed-point text amounts, area and readings through NAT.Database.Backend.Text_Type (2, 2 and 4 fractional digits respectively, no floating point), and byte-exact UTF-8; time values delegate to NAT.Database.Backend.Time_Type without application-specific serialization. SQLite uses NAT.Database's UTC fractional timestamp text. Leap seconds cannot be represented in that format and are rejected. Each mapping uses scoped NAT.Database statements with 1-based parameters and columns. The statements finalize before transaction completion. The native connection and prepared-statement contract belongs entirely to NAT.Database.

The business project imports `vendor/nat/nat_database.gpr` directly. NAT_DATABASE_BACKEND is selected at compile time and IMO constrains that scenario to SQLite. The IMO project selects src/database/<backend> using that same scenario; the common IMO.Database specification is paired with exactly one backend-specific body. The SQLite-specific public initializer lives in the same selected source directory. Core's default initializer delegates to IMO.Database.Initialize without a SQLite filename; only the selected Database body chooses the default location. This revision implements SQLite only; MySQL, Oracle, Native and Mock need their own schema/composition work. SQLite :memory: serves the default disposable context, while IMO.Application.SQLite.Initialize (Filename) opens a persistent file. Every table has its own native SQLite AUTOINCREMENT sequence. A fresh temporary database starts new sequences; stale objects remain guarded by their application session. Persistent sequences survive reopening and do not automatically reuse committed deleted IDs. Both modes use the same table packages. One owning task and one active context are supported.

The complete initial SQLite schema uses version 17 with native table-local IDs, foreign keys and indexes. An empty database is initialized transactionally. A standalone, explicitly invoked Python migration in migration/sqlite/010_natdb_time.py converts version-9 time values to NAT.Database's SQLite format, creates a pre-migration backup, preserves GNAT nanosecond precision and rolls back on invalid values (including leap seconds). The standalone migration/sqlite/011_decimal_text.py converts version-10 scaled integers exactly to canonical decimal TEXT, rebuilding the affected tables with their constraints and indexes, preserving IDs and timestamps and creating a v10 backup. The standalone migration/sqlite/012_field_names.py renames fourteen version-11 columns transactionally to match the lowercased domain field names in schema.xml while preserving values, constraints and IDs, with a v11 backup. The standalone migration/sqlite/013_table_ids.py rebuilds version-12 tables with AUTOINCREMENT, preserves existing IDs and values, removes imo_identity, seeds each table sequence from the previous high-water mark or its highest existing ID (whichever is larger), and creates a v12 backup. Inserts omit id and retrieve last_insert_rowid() on the same connection before commit. External SQL inserts can do the same, but bypass Core rules. The standalone migration/sqlite/014_decimal_constraints.py removes the thirteen decimal CHECK expressions from nine version-13 tables, retaining TEXT NOT NULL, existing values, identities, exact sqlite_sequence counters and other constraints with a v13 backup. Decimal formatting belongs to Values and business validation to Core. For direct SQL use quoted canonical decimal strings; noncanonical stored values are rejected by Values on read, not by SQLite on write. The XML remains independent of database mapping metadata. Lists remain ID-ordered; monetary and area aggregates and comparisons are computed using Ada fixed-point values, not SQL text ordering or REAL. Unrelated files and unsupported schemas are rejected; no automatic migration runs at initialization. Historical SQL files are retained for reference. Save and Delete are standalone atomic writes; a failed write cannot assign a new ID to the caller. The explicit migration migration/sqlite/015_bank.py adds the two bank tables to version 14 atomically with a v14 backup and no changes to legacy tables. Public multi-entity transactions and concurrent writers remain out of scope. The explicit v15 to v16 migration adds the nullable unique payment source FK without altering existing payment values. The explicit v16 to v17 migration adds the corresponding nullable unique invoice source FK with a v16 backup; existing invoice values, IDs and sequences are retained. Bank import, payment assignment and explicit payment snapshot deletion are specific atomic single-table batch operations. Explicit bank snapshot deletion also unlinks payments and invoices within the same write transaction through a private compile-time Storage hook; none of these operations exposes a generic public transaction API.

### Banking

Bank accounts are independent business objects with normalized unique IBANs and currency. A transaction has exactly one saved bank account; accounts cannot be deleted, or have their IBAN/currency changed, while transactions exist. The Model stores original booking metadata, dates, signed fixed-point amounts and status; the GUI displays the imported transaction values read-only, with an explicit confirmed action to remove all source rows across accounts and years. CSV parsing and validation are in Core.Bank_Import, the public API is IMO.Bank_Import, and Database.Bank_Transaction uses the existing private Storage generic to insert the validated batch in one transaction. Duplicate detection compares all mapped fields except the database ID and matches stored occurrences individually; it does not treat the optional End-to-End reference as globally unique. Pending rows are skipped; unsupported populated fields and invalid rows reject the entire batch. Import itself does not create payments. The existing IMO.Payments package implements the explicit Assign_Bank_Transactions operation: use positive booked EUR rows, valid normalized payer IBAN, and exactly one active lease on the booking date. Skip ambiguous, unmatched and potentially manually recorded payments (same lease/amount and booking or value month), and never compare payment amounts against rent demands. Store the bank reference as an optional Id_Type (No_Id maps to SQL NULL), unique when assigned, with restricted single-object deletion of the source. The explicit `IMO.Bank_Transactions.Delete_Bank_Transactions` batch first validates unchanged snapshot records and nulls their payment and invoice source references in the same atomic transaction as deleting them. Linked payments and invoices, all their other values, manual records and bank accounts are preserved. Failure rolls back both operations. The GUI confirms the complete snapshot count independently of its account/year filters. Reimport does not restore old references automatically; detached payments use the manual-match rule. Manual payments and edits remain available. Deleting a linked payment releases its source for another explicit assignment. The batch assignment and deletion APIs remain available to programmatic callers, but the GUI uses explicit single-payment creation and deletion. The bank transaction page exposes a detached selectable cell value for copying and typed application-side sorting (default oldest booking date first) via NAT column-click events; no new application packages or pages are required. The bank transaction page highlights source rows referenced by the current public payment snapshot in yellow and the invoice snapshot in brown using NAT row backgrounds; matching by IBAN alone is not sufficient. The shell opens a custom NAT modal invoice form above the selected booked negative EUR transaction, prefilled with its counterparty, booking date as a provisional invoice date, absolute amount and purpose. The modal and ordinary invoice page share validation and persistence. Successful Save closes the modal and updates the existing bank row markings without rebuilding or re-sorting the table; the last sort column and direction also survive page navigation within the session; cancellation preserves it without writing any records. The typed Invoice.Create overload accepts a saved Building and Bank_Transaction, validates the source and prepares an unsaved draft; Save revalidates the source, requires real invoice data and retains the unique optional source reference. The source is not editable on an existing invoice. For positive booked EUR transactions the shell opens a corresponding modal payment form. The Core uses the same normalized IBAN and active-lease matcher for the lease suggestion as for the programmatic batch. A unique match is preselected; otherwise the user selects a lease. The typed Payment.Create overload accepts a saved Lease and Bank_Transaction, prefills a detached draft, and Save revalidates the positive booked EUR source and its exclusive reference; source changes require reopening the payment. Save closes the modal, updates the yellow row marking in place, and leaves bank filters and sorting unchanged; cancellation writes nothing. Deleting an invoice releases its source; bulk source deletion detaches invoices as well as payments in one transaction without deleting business records. The invoice page filters its detached typed snapshot by building and invoice calendar year, initially all; it sums visible fixed-point amounts and sorts by invoice date or case-insensitive Unicode supplier name with date/ID tie-breakers. Sorting preserves the editor identity and values, and Save/Delete retain the filters and sort direction. The payment page filters the detached snapshot by lease and calendar year, displays the exact fixed-point total of visible payments and sorts it oldest date first, with a clickable date heading that reverses typed date/ID order while preserving the editor contents and selected payment. Filters retain the active sort direction. The payment page retains individual editing and confirmed deletion; the programmatic IMO.Payments.Delete_Payments API deletes exactly its supplied snapshot atomically through Core and the private Storage batch; missing, duplicate or changed records roll back the operation. Other payments and source bank transactions are untouched. The public list remains a detached snapshot; Clear never deletes persisted records.

## 7. Frontend — Usability

A frontend is a client of the application, not a dependency of it and not a storage backend.

- GUI: use NAT.GUI's public API for native desktop or local browser interaction.
- CLI: invoke the same business operations from a terminal.
- Web/API: expose workflows through appropriate request/response interfaces.

The optional NAT desktop client in src/gui is built separately through gui.gpr. It uses NAT.GUI's public panels, menus, tables, selectors, entries and confirmation dialogs and IMO's public Object and List APIs for Property, Building, Unit all five metering entities, Invoice and the six rental/financial entities. The IMO.GUI root is a namespace. IMO.GUI.Main owns the desktop shell, window and navigation, using one page descriptor table to define the sidebar, menu, headings and Build/Refresh callbacks; each child page (IMO.GUI.Overview, IMO.GUI.Properties, IMO.GUI.Buildings, IMO.GUI.Units the five matching metering pages, IMO.GUI.Invoices and the six rental/financial pages) owns its widgets, list snapshots and event handlers. Shared GUI controls and presentation helpers live under src/gui/components in the IMO.GUI.Components namespace. IMO.GUI.Main exposes only Run; IMO.GUI.Components.Style provides shared presentation and layout without business behavior. IMO.GUI.Components.Field composes a label and text entry with consistent field errors; IMO.GUI.Components.Selector maps native indices to business IDs and captions; IMO.GUI.Components.Table shares the selection and activation callbacks; IMO.GUI.Components.Editor owns the standard editor layout, action buttons, confirmation and status workflow. Each page supplies its own typed Save, Delete, reset and refresh operations; these components know no entity-specific fields or business rules. IMO.GUI.Components.Utils contains shared presentation types and general string conversions and IMO.GUI.Components.Dialog manages confirmation dialogs with the window supplied by the shell. Entity-specific formatting and parsing belong to the relevant page packages. Pages rebuild under the shell's page panel, whose destruction invalidates their previous controls. The ADX desktop shell uses a grouped sidebar and a live dashboard displaying counts of properties, buildings and units plus total unit area, derived from public list snapshots. Unimplemented modules have no navigation entries or fabricated data. It maps selected table rows to typed identities through detached list snapshots and selected parent/type IDs through IMO.GUI.Components.Selector; child creation selects a saved parent, and editing does not reassign the parent. Each entity page has a table and an inline editor below it. Selecting a row loads its current values; + Neu clears the form and selection. Failed saves retain the fields; deleting requires confirmation. NAT is included as a pinned source snapshot in vendor/nat with provenance recorded in vendor/README.md; the GUI projects import the bundled module projects directly, without a separate checkout. The default IMO build remains independent of NAT.GUI, NAT.Web, NAT.Net and desktop GUI libraries. All frontend dependencies remain outside the default IMO build.

Keep business validation and calculations in Core. A frontend may perform presentation-level validation, format values and coordinate workflows, but it cannot bypass the Public API to write business data directly. An executable's composition root configures backend and frontend together. The Memory entry point GUI_Main and the optional GUI_SQLite_Main initialize the chosen Public application context before invoking IMO.GUI.Main.Run (Storage_Status), then shut it down on both normal and exceptional exit. IMO.GUI.Main owns only the desktop lifetime and displays the caller's status text; the pages do not know which storage is active. The IMO_STORAGE scenario in gui.gpr selects the entry point, source directories and link libraries independently of NAT_BACKEND. Both storage modes use SQLite through NAT.Database; they keep separate executables and object directories. The persistent GUI opens demo.db. The independent application library has no frontend or NAT.GUI imports.

The experimental browser composition is built through gui_web.gpr, importing nat_gui_web.gpr instead of nat_gui.gpr. Only this composition brings in NAT.Web and NAT.Net transitively. It reuses the same entry points, GUI packages and storage modes without changing the business API or schema. Browser and desktop object directories are separate; executable names remain shared. The current NAT browser adapter listens on loopback port 8088, supports one session and implements synchronous standard confirmation with an isolated nested HTTP event loop. Custom modal forms use the same isolated nested HTTP event loop; file selection remains unsupported. It is not a remote, authenticated or multi-user application.

## 8. Consistency across ADX applications

IMO and WAWI should share conventions, not a dependency on each other.

| IMO | WAWI |
| --- | --- |
| IMO.Application | WAWI.Application |
| IMO.Buildings | WAWI.Artikel |
| IMO.Leases (planned) | WAWI.Auftraege (illustrative) |
| IMO.Model.Types | WAWI.Model.Types |
| IMO.Model.Buildings | WAWI.Model.Artikel |
| IMO.Core | WAWI.Core |
| IMO.Database | WAWI.Database |

Both use the same logical source organization, explicitly initialized default application context, typed Object API (Create/Open/Save/Delete/Get_*/Set_*), List API (Load/Clear/Count/Is_Empty with native Ada element iteration), identity/lifetime conventions, storage contracts and optional frontends. For example, WAWI.Application.Initialize; Kunde.Create; Kunde.Save; Auftrag.Create (Kunde); follows the same conventions as IMO, without sharing the implementation. Each defines its own business rules and storage contract. Extract shared utility libraries only after real duplication has been demonstrated. Do not build a speculative ERP framework or introduce a dependency on WAWI.

## 9. Language, verification and evolution

Target Ada 2012 and GNAT/GPRbuild. Prefer standard Ada and keep foreign interfaces isolated. Use contracts to clarify meaningful invariants, but enforce essential integrity checks even when assertions are disabled. Keep lifecycle and resource ownership explicit; use controlled types where they solve a real ownership problem.

Develop executable examples using the Public API and shared backend conformance tests. Verify explicit initialization and shutdown, default temporary SQLite behavior, state transitions, identity and reference lifetimes, stale handles across application sessions, invalid relationships, save/delete semantics, empty and filtered lists, reload/clear behavior, detached record and list readability, native container iteration and local list edits, native element iteration, exact calculations, transactions, rollback and error paths. Run relevant tests with assertions enabled and disabled. A build alone is not evidence of correctness.

Develop in small vertical increments: application foundation and Memory; properties, buildings and units; tenants and leases; rent and payments; costs and invoices; meters and consumption; billing; persistent storage; optional frontends. Build the first useful business slice before generalizing the storage contract. Introduce each abstraction only when it has a concrete purpose.

Before 1.0, refine the API deliberately. After 1.0, preserve documented source compatibility where practical. Update this document and tests when architectural decisions change.

This design is the architecture baseline, not an inventory of implemented features. The initial Property, Building and Unit implementation uses monotonic Memory identifiers, editable objects whose lifecycle is derived from session and record identity, one shared Model data record per entity and standard Ada vectors. Property contains a name; Building contains its Property_Id, name and address; Unit contains its Building_Id, name, positive decimal fixed-point area in square metres (Area_Type, delta 0.01) and an integer Floor (0 = ground floor, negative values = below ground). Core validates nonblank names, required parents and restricted deletion at both relationship levels. Filtered lists accept a saved editable parent or a detached parent record validated in the active store. Copies of records and lists remain readable between sessions; editable handles are session-checked. The separate metering entities extend the same model with typed relationships, date/value validation and restricted deletion. No external storage, transaction API, concurrent access, consumption calculation or further business modules are implemented.

The developer verified the previous two-entity baseline at commit `673b9fe` on Linux: all eight tests passed with assertions enabled and disabled, with no compiler warnings. The English three-level API deliberately replaces the initial German API before a stable release; there are no compatibility aliases. The extended eleven-test suite, including the new Memory_Storage regression, requires fresh compilation and testing; GNAT/GPRbuild were unavailable in the editing environment.

## 10. Design review question

**Can Ada express this requirement directly, or do we really need another abstraction?**

Choose the simplest design that preserves correctness, independence and a clear public API.
