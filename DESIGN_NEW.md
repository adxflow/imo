# IMO — New Architecture

> Simple by design. Safe by construction. Built to last.

Status: proposed target design, not implemented or compiler-verified. This document supplements DESIGN.md for review; existing implementation and development instructions remain authoritative until migration is approved.

## 1. Goals

Preserve the existing public API and business semantics. Simplify internal architecture through Ada 2012 language features: abstract tagged limited types, generics, class-wide template methods, private packages and static storage selection. Keep IMO independent of NAT and the future standalone DB project. The default Memory build requires only standard Ada.

## 2. Architecture

```text
GUI / CLI / Web
       |
Public API (existing entity packages)
       |
Object base + Generic_Objects
       |
Core (business rules and session)
       |
Storage (common typed package specifications)
       |
       +-- Memory (Ada containers)
       +-- SQL (optional external DB library)

Model / Types: shared independent value types
```

The storage alternatives are selected at build time, not simultaneously dispatched through a runtime backend object. Remove the large IMO.Backend limited interface and its access pointer only after equivalent storage behavior is verified. Do not emulate SQL in the native Memory implementation.

## 3. Source organization

```text
src/
  public/      existing IMO.Application and entity packages
  objects/     IMO.Object, private generic object implementation
  model/       shared records, types and vectors
  core/        session and entity-specific business rules
  storage/     common typed storage specifications
    memory/    selected bodies and generic memory storage
    sql/       selected bodies, generic SQL storage and typed mappings
  frontend/    gui, cli, web
examples/
tests/
vendor/        NAT snapshot; optional DB dependency when available
```

Package names are illustrative; avoid empty packages and unnecessary hierarchy. Public specifications must not expose Core or concrete storage dependencies. Private generic instantiation and private completion must be verified with GNAT; if needed retain small compatibility wrappers or use composition.

## 4. Public API

Preserve existing entity names, types, signatures, prefixed notation and package-qualified calls, record equality, vector aliases and list iteration. No client migration is required for existing operations.

```ada
Property.Create;
Property.Set_Name ("Sonnenhof");
Property.Save;
Building.Create (Property);
Building.Save;
Unit.Create (Building);
Unit.Set_Name ("Unit 1");
Unit.Set_Area (85.50);
Unit.Save;
```

The eight existing entities are Property, Building, Unit, Metertype, Building_Meter, Building_Meter_Reading, Unit_Meter and Unit_Meter_Reading. Preserve typed mandatory parent arguments and all existing business invariants. Lists remain detached vector snapshots, readable without an active session; Load replaces contents only on success. No generic public collection framework.

## 5. Object architecture

Use an abstract tagged limited Object_Type for common session and lifecycle state. A private generic implementation supplies typed record storage and CRUD hooks, parameterized by record type, empty record, identity accessor and Core operations. Concrete entity packages retain business-specific Create, getters, setters and list operations.

Illustrative base declaration:

```ada
type Object_Type is abstract tagged limited private;

procedure Open (Item : in out Object_Type'Class; Id : Id_Type);
procedure Save (Item : in out Object_Type'Class);
procedure Delete (Item : in out Object_Type'Class);
function Get_Id (Item : Object_Type'Class) return Id_Type;

-- Private primitive hooks:
procedure Do_Open (Item : in out Object_Type; Id : Id_Type) is abstract;
procedure Do_Save (Item : in out Object_Type) is abstract;
procedure Do_Delete (Item : in out Object_Type) is abstract;
function Do_Get_Id (Item : Object_Type) return Id_Type is abstract;
```

Class-wide template methods enforce session and lifecycle checks before dispatching to private hooks. Hooks delegate to Core, never directly bypass business validation. Keep typed record access internal. Do not expose generic instances or raw editable record setters. Class-wide operations are not inherited primitive operations; preserve existing package-qualified APIs with explicit forwarding where required. Verify private extension legality and dispatching with a minimal Property/Unit prototype before rollout.

## 6. Lifecycle and dirty tracking

Proposed common state:

```ada
type Object_State_Type is (Unbound, New_Object, Clean, Modified);
```

Session validity is independent of this local state: a bound object from an earlier session is stale and must be rejected at identity/storage boundaries.

| Operation | Result on success |
| --- | --- |
| Create | New_Object |
| Open | Clean |
| Setter on Clean | Modified when value changes |
| Setter on New_Object | New_Object |
| Save | Clean |
| Reload existing object | Clean |
| Delete existing object | Unbound |
| Reset | Unbound |

Proposed additive API: Get_State, Is_Bound, Is_New, Is_Modified, Reload, Reset. Is_Modified includes unsaved new objects. Define dirty tracking as changes since last successful load/save, conservatively retaining Modified until save/reload/reset; no baseline record comparison required. Preserve existing local getter/setter behavior, including access outside an active session; such access must not bind an unbound object or revive a stale one. Reset discards local data without deleting persisted records. Reload explicitly discards local changes and requires a valid saved identity. Failed operations preserve local state and data; use temporary records where needed. Session, identity and state invariants must be tested together.

No implicit Save, Delete or Commit during finalization. Controlled types are appropriate for resource cleanup and lock guards, not automatic business writes.

## 7. Model and Core

Keep Model independent: one plain record and standard vector instance per entity, existing universal Id_Type and No_Id, existing decimal fixed-point types and public aliases. Do not change numeric representations or public type identity.

Core remains authoritative for business validation, identity, parent relationships, restricted deletion and future business calculations. Keep entity-specific rules in matching private child packages and avoid circular dependencies. Preserve existing rules from DESIGN.md and existing tests, including metering and reading rules. Core calls common typed Storage packages, not concrete implementations.

Keep one explicitly initialized application context and existing owner-task policy initially. Initialize, Is_Initialized and Shutdown retain existing behavior, including stale session rejection and cleanup on initialization failure. Do not claim concurrent application access merely because a database connection is synchronized. Multi-task access and multi-entity transactions require a separate reviewed contract and tests.

## 8. Storage

Each entity has one common typed specification and alternative bodies, selected by GPR source configuration.

```ada
private package IMO.Storage.Units is
   procedure Save (Item : in out Unit_Record_Type);
   function Get (Id : Id_Type) return Unit_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Unit_Vectors.Vector;
end IMO.Storage.Units;
```

Memory bodies instantiate a common generic over native Ada containers; SQL bodies instantiate a common generic over typed SQL mappings. Preserve shared identity allocation, missing-record behavior, atomic writes, exact decimal representation and list snapshot semantics. Keep Memory independent of SQLite and DB. Preserve persistent data across initialization/shutdown and maintain schema compatibility or provide explicit migration. SQL must use parameterized statements and transactions. Do not duplicate business rules in storage.

Use explicit IMO_STORAGE=memory or sqlite build selection (default memory), separate object directories and independent NAT_BACKEND selection. Preserve existing initialization entry points in their supported builds. Runtime switching between native Memory and SQL in one binary is deliberately not a goal; verify existing callers and document any build-level compatibility impact before migration. SQLite :memory: is useful for SQL tests but does not replace native Memory.

## 9. External projects

NAT is an independent GUI toolkit. The future DB library is an independent SQL library, with its own Connection, Statement, Transaction and native drivers. IMO consumes DB only through optional SQL storage. DB must not depend on IMO. DBDESIGN.md remains a separate proposal; do not implement or extract DB as part of this IMO redesign. Until DB is available, retain the existing SQLite driver behind the SQL adapter or defer that migration. Preserve working SQLite support.

## 10. Tests and migration

1. Preserve current main baseline and create a backup snapshot before code changes; continue development on main.
2. Compile a minimal Object/Generic_Objects prototype in Ada 2012; verify private visibility, abstract hooks, existing prefixed and package-qualified calls.
3. Migrate one entity and then all eight, preserving existing behavior. Add lifecycle, dirty tracking, stale session, reset/reload and exception tests.
4. Introduce common Storage specs and Memory bodies, then adapt existing SQL implementation. Remove runtime backend interface only after both alternatives pass.
5. Run existing Memory, SQLite and GUI suites in both assertion modes, add common storage conformance tests and persistence regression checks. Verify dependency-free Memory builds and existing examples. Test failure paths and native GUI builds where available.
6. Review actual results, update README, DESIGN.md and AGENTS.md together when adopting the new architecture. Do not silently override current development rules.

Future business modules (tenants, leases, rents, payments, invoices, expenses, consumption and service charge statements) are outside this migration.

## 11. Design rules

Use abstract types for shared state, generics for demonstrated typed repetition, template methods for common checks, private types for encapsulation, protected types for justified synchronization, controlled types for resource ownership and GPR scenarios for static selection. Introduce interfaces only for concrete independent capability contracts. No speculative ORM, registry, dependency-injection framework or automatic business persistence.

The target is a small, strongly typed, maintainable Ada application library. Simplicity and correctness take precedence over eliminating every forwarding procedure.
