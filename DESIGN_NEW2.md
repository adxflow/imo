# IMO — Alternative Greenfield Architecture

> Simple by design. Safe by construction. Built to last.

Status: independent design proposal, not implemented or compiler-verified. This explores a clean-slate Ada application without requiring compatibility with DESIGN.md or DESIGN_NEW.md. Neither existing design nor implementation is replaced by this document.

## 1. Philosophy

Use a hybrid of modular, data-oriented and object-oriented programming. Organize by business capability rather than imposing a universal entity hierarchy or mandatory Public/Model/Core layers. Use records for business values, packages for business operations, and limited objects for resources with meaningful lifetimes. Prefer Ada's language facilities over ORM frameworks and speculative abstractions.

## 2. Architecture and organization

```text
Desktop / Web / CLI
        |
Application context and transactions
        |
Business modules
  Properties / Buildings / Units / Tenants / Leases
  Metering / Accounting / Payments / Billing
        |
Typed persistence and queries
        |
Memory / SQLite / PostgreSQL
```

```text
imo/
  src/
    imo.ads
    imo-types.ads
    imo-errors.ads
    imo-application.ads / adb
    properties/
    buildings/
    units/
    tenants/
    leases/
    metering/
    accounting/
    payments/
    billing/
    persistence/
      memory/
      sql/
  frontend/
    desktop/
    web/
    cli/
  examples/
  tests/
  imo.gpr
```

Each business module owns its data types and operations. Introduce private child packages for validation, queries or persistence mappings only when justified. Maintain acyclic dependencies; persistence must not depend on frontend code. Keep NAT optional and isolate native database bindings in a separate library where practical. The native Memory implementation should remain usable without external database libraries.

## 3. Explicit application instances

Replace the implicit global application context with an explicit limited object.

```ada
package IMO.Application is
   type Application_Type is tagged limited private;

   procedure Open
     (App      : in out Application_Type;
      Filename : String);

   procedure Close (App : in out Application_Type);

   function Is_Open
     (App : Application_Type) return Boolean;

private
   -- Representation to be designed.
end IMO.Application;
```

This is an illustrative specification, not a complete compilable package. Each application owns its storage context and resources. Multiple independent applications may coexist:

```ada
App_2025 : Application_Type;
App_2026 : Application_Type;

App_2025.Open ("2025.db");
App_2026.Open ("2026.db");
```

Define explicit Memory initialization and storage selection during implementation. Do not rely on global active database state. Define task ownership, context lifetime, close behavior and transaction ownership before claiming concurrency support.

## 4. Typed identities

Use distinct derived integer types rather than a universal assignment-compatible identity:

```ada
type Property_Id_Type is new Long_Long_Integer;
type Building_Id_Type is new Long_Long_Integer;
type Unit_Id_Type     is new Long_Long_Integer;
type Tenant_Id_Type   is new Long_Long_Integer;
type Lease_Id_Type    is new Long_Long_Integer;
```

Reserve zero as the unassigned identity for each type and validate saved identities at business boundaries. Distinct types prevent accidental cross-entity assignments at compile time. They do not prove that an identity belongs to a particular application instance; store provenance and cross-context use require an explicit policy.

## 5. Business records and operations

Prefer plain records for ordinary editable business data. Avoid mandatory getters, setters, entity inheritance and universal object state. For example:

```ada
with Ada.Strings.Unbounded;
use Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with IMO.Types;
use IMO.Types;
with IMO.Application;
use IMO.Application;

package IMO.Units is
   type Area_Type is delta 0.01 digits 12;

   type Unit_Record is record
      Id          : Unit_Id_Type := 0;
      Building_Id : Building_Id_Type := 0;
      Name        : Unbounded_String;
      Area        : Area_Type := 0.0;
      Floor       : Integer := 0;
      Info        : Unbounded_String;
   end record;

   package Unit_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unit_Record);

   function Create
     (Building_Id : Building_Id_Type) return Unit_Record;

   procedure Save
     (App  : in out Application_Type;
      Item : in out Unit_Record);

   function Get
     (App : Application_Type;
      Id  : Unit_Id_Type) return Unit_Record;

   procedure Delete
     (App : in out Application_Type;
      Id  : Unit_Id_Type);

   function Get_List
     (App : Application_Type) return Unit_Vectors.Vector;

   function Get_List
     (App         : Application_Type;
      Building_Id : Building_Id_Type) return Unit_Vectors.Vector;
end IMO.Units;
```

Signatures are illustrative; determine whether read operations require an in-out context or internally managed connection state. A record is a detached value, not a live database handle. Direct field edits do not persist data:

```ada
Unit.Name := To_Unbounded_String ("Wohnung 1");
Unit.Area := 85.50;
IMO.Units.Save (App, Unit);
```

Validate required relationships, immutable persisted parent assignments, names, area, meter dates and other business invariants at authoritative operation boundaries. Public record fields can be changed locally; storage operations must reject invalid or unauthorized identity/relationship changes. Define insert versus update, missing records, detached snapshots and stale updates explicitly. Dirty tracking can live in an editor or workflow rather than every entity. Use private value types when invariants genuinely require encapsulation.

## 6. Transactions from the beginning

Property management is a transactional business application. Accounting, invoices, payments and billing require atomic multi-entity operations.

```ada
declare
   Transaction : Transaction_Type;
begin
   Transaction.Start (App);

   IMO.Invoices.Save (Transaction, Invoice);
   IMO.Accounting.Post (Transaction, Booking);
   IMO.Payments.Save (Transaction, Payment);

   Transaction.Commit;
end;
```

Use a limited controlled transaction resource where appropriate. An uncommitted transaction attempts rollback on finalization, never automatic commit. A failed rollback must mark the affected connection/context unusable until recovered. Define isolation, nesting, transaction ownership, resource lifetimes, failure handling and the visibility of pending changes. Save within an explicit transaction must not commit the outer transaction. Define what happens to caller records and allocated identities after rollback. Memory and SQL should provide equivalent documented transactional semantics; the exact implementation is an open design question.

## 7. Persistence

Keep typed business operations independent of SQL syntax and native handles. Use generics for proven repetition in typed record storage and mapping. Keep parameter binding, native connection/statement lifetime and database-specific behavior in persistence or the independent DB library. Use exact fixed-point representations, parameterized SQL, schema versions and atomic writes. Do not assume a runtime interface or static GPR selection is inherently required: choose after evaluating multiple contexts, backend substitution and dependency-free builds. Memory is genuine native storage, not merely SQLite in-memory mode.

## 8. Ada language facilities

| Facility | Intended use |
| --- | --- |
| Records | Business data and detached snapshots |
| Derived types | Distinct entity identities |
| Decimal fixed point | Money, quantities and areas |
| Private types | Encapsulation and meaningful invariants |
| Tagged limited types | Stateful resources |
| Abstract types | Shared resource behavior where justified |
| Generics | Typed persistence and proven reuse |
| Limited_Controlled | Resource ownership and transaction rollback |
| Protected types | Synchronization where needed |
| Tasks | Background work with defined ownership |
| Child packages | Business modularization |
| Contracts | Preconditions and postconditions |
| Standard containers | Lists and data structures |

Essential integrity checks must work with assertions disabled. Use OOP selectively for application contexts, connections, statements, transactions, GUI controls and stateful document generation. Do not force Property, Building, Unit, Tenant, Invoice or Payment records into an inheritance hierarchy.

## 9. Example application

```ada
with Ada.Strings.Unbounded;
use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;

procedure Main is
   App      : IMO.Application.Application_Type;
   Property : IMO.Properties.Property_Record;
   Building : IMO.Buildings.Building_Record;
   Unit     : IMO.Units.Unit_Record;
begin
   App.Open ("immobilien.db");

   Property.Name := To_Unbounded_String ("Sonnenhof");
   IMO.Properties.Save (App, Property);

   Building.Property_Id := Property.Id;
   Building.Name := To_Unbounded_String ("Haus A");
   IMO.Buildings.Save (App, Building);

   Unit.Building_Id := Building.Id;
   Unit.Name := To_Unbounded_String ("Wohnung 1");
   Unit.Area := 85.50;
   IMO.Units.Save (App, Unit);

   App.Close;
end Main;
```

This example illustrates the API, not an atomic three-entity workflow. Use a shared explicit transaction when the changes must succeed or fail together. Resource cleanup on exceptional exit must be defined by the application implementation.

## 10. Comparison

| Area | DESIGN.md | DESIGN_NEW.md | DESIGN_NEW2.md |
| --- | --- | --- | --- |
| Organization | Layers | Layers and object base | Business modules |
| Business entities | Editable objects | Generic derived objects | Records and package operations |
| Context | Global | Global initially | Explicit instances |
| IDs | Universal | Universal | Entity-specific derived types |
| Getters/setters | Yes | Yes | Usually unnecessary |
| Dirty tracking | No | Central object state | Optional editor/workflow |
| Transactions | Future | Separate reviewed contract | Foundational |
| Inheritance | Backend interface | Entity object base | Selective resource types |
| Generics | Storage | Storage and objects | Primarily storage |
| Multiple stores | Not supported | Not initially | Design goal |

## 11. Verification and open decisions

Prototype the explicit application context, typed IDs and a Property/Building/Unit vertical slice in Ada 2012. Verify two independent contexts, invalid relationships, detached snapshots, rollback, resource finalization, persistence, exact values and assertion-independent validation. Test Memory and SQL conformance before expanding accounting and billing. Decide storage selection, record provenance, optimistic concurrency, transaction rollback effects on caller records, and exact package dependency boundaries before implementation.

This proposal deliberately changes the public API and is not a migration commitment. No implementation or compiler verification has been performed. Existing DESIGN.md, DESIGN_NEW.md, DBDESIGN.md and AGENTS.md remain unchanged.
