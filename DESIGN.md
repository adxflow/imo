# IMO — Immobilienverwaltung

> Simple by design. Safe by construction. Built to last.

## 1. Design philosophy

IMO is an independent, native Ada application for property management. Its public API is the application from the developer's perspective. The Core implements the business rules. The Backend is replaceable. The Frontend is optional.

Use Ada's language features rather than inventing framework mechanisms. Prefer strong typing, explicit ownership, composition, compile-time guarantees and meaningful contracts. Introduce abstractions only for concrete requirements.

The architecture follows the same principles as NAT (Native Ada Application Toolkit) and is intended to provide a consistent model for other independent ADX applications, such as WAWI (Warenwirtschaft). A shared architectural vocabulary does not require a shared application framework.

## 2. Architecture

| Area | Design goal | Responsibility |
| --- | --- | --- |
| Public | Simplicity | Typed application API and business objects |
| Core | Correctness | Business rules, identity, relationships, validation and transaction coordination |
| Backend | Replaceability | Typed storage contract and concrete data storage implementations |
| Frontend | Usability | Optional interaction with users or external systems |

```text
        GUI / CLI / REST
               |
            Public
               |
              Core
               |
      IMO.Backend (contract)
          ^           ^
          |           |
        Memory      SQLite
```

Arrows denote dependencies, not runtime call direction. Public bodies use Core services; Core uses the abstract backend contract. Memory and SQLite implement that contract. A private composition point may select or construct the default Memory implementation; business logic must depend only on the contract. Frontends use the Public API, not Core or raw storage operations.

The complete application must be usable without NAT, a database server, SQLite, a web server or any other external runtime library. The default Memory backend is real, functional storage, not merely a test double. A concrete persistent backend and a frontend can be added independently. The application must not require either.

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
│   ├── core/
│   │   └── imo-core.ads
│   └── backend/
│       ├── imo-backend.ads
│       └── memory/
├── frontend/
│   ├── gui/
│   ├── cli/
│   └── api/
├── examples/
├── tests/
├── imo.gpr
├── DESIGN.md
├── AGENTS.md
└── README.md
```

The Public API uses direct child packages of IMO, not an additional Domain or Public namespace. Core and Backend are identifiable implementation areas. Frontends belong outside the library source tree. Separate build projects or explicit source selection must prevent optional dependencies from entering the default build. Keep all backends independently testable. Do not create placeholder packages purely to match this tree.

### Planned public packages

- IMO.Application, IMO.Types
- IMO.Haeuser, IMO.Wohnungen, IMO.Mieter, IMO.Mietvertraege
- IMO.Mieten, IMO.Zahlungen, IMO.Rechnungen, IMO.Kosten
- IMO.Zaehler, IMO.Zaehlerstaende, IMO.Verbrauch, IMO.Abrechnungen

Names and individual operations are provisional until their requirements are established. Use German business terms with consistent English operation names; Ada source identifiers should use ASCII spelling. User-facing text supports UTF-8.

## 4. Public — Simplicity

Design the public usage first. Keep specifications authoritative and hide internal representations in private types. A typical application should read naturally, like NAT.

Illustrative API (design sketch, not implemented):

```ada
with IMO.Application;
with IMO.Haeuser;
with IMO.Wohnungen;
with IMO.Mieter;
with IMO.Mietvertraege;

procedure Example is
   App      : IMO.Application.Application_Type;
   Haus     : IMO.Haeuser.Haus_Type;
   Wohnung  : IMO.Wohnungen.Wohnung_Type;
   Mieter   : IMO.Mieter.Mieter_Type;
   Vertrag  : IMO.Mietvertraege.Mietvertrag_Type;
begin
   App.Create;

   Haus.Create (App);
   Haus.Set_Name ("Musterhaus");
   Haus.Save;

   Wohnung.Create (Haus);
   Wohnung.Set_Name ("Wohnung 1");
   Wohnung.Set_Flaeche (85.50);
   Wohnung.Save;

   Mieter.Create (App);
   Mieter.Set_Name ("Max Mustermann");
   Mieter.Save;

   Vertrag.Create (Wohnung, Mieter);
   Vertrag.Set_Kaltmiete (650.00);
   Vertrag.Set_Nebenkosten (150.00);
   Vertrag.Save;
end Example;
```

Prefer meaningful operations, distinct entity and identifier types, and prefixed notation. Use names such as Create, Open, Close, Save, Delete, Get_*, Set_*, Add_*, Remove_*, Is_* and Has_* where their semantics fit. Do not introduce a universal entity base class, dynamic property maps, generic CRUD managers or SQL-oriented APIs for ordinary clients.

The public API may expose stable, typed business identifiers and immutable values needed by clients. It must not expose SQL statements, database handles, native GUI handles or internal containers.

## 5. Core — Correctness

### Application instance and object identity

An Application_Type represents one independent business application instance and its storage context. Multiple instances must not accidentally share mutable state. Avoid hidden global managers. Each entity has a typed identity, scoped to the appropriate application/store. An entity and its Ada reference are separate concepts.

Use tagged limited private types for stateful handles where identity, ownership and non-copyability are meaningful. Use ordinary value types for amounts, dates and addresses where appropriate. Use distinct identifier types to prevent confusing a Haus_Id with a Wohnung_Id. Do not use a physical database row position, memory address or GUI selection as business identity.

A saved entity remains part of the application when an Ada handle is closed or finalized. Closing or finalizing a handle must not delete business data. Deletion is an explicit business operation with appropriate relationship and history checks. No implicit cascading deletion merely because Ada objects have parent-child references.

The intended editing model is Create/Open, Set_*, Save, Close and explicit Delete. Create prepares a new object; Save validates and applies a complete change to the selected store. Close releases the reference without implicitly saving unsaved edits. Required attributes can be validated at Save rather than on every intermediate setter. A saved Memory entity survives handle closure, but Memory does not provide durability across application shutdown. Finalization must not silently commit pending changes.

Exact identity representation, handle invalidation, stale-reference handling, optimistic concurrency and application/backend lifetime protocols must be defined and tested before exposing them as stable API. Reject cross-application relationships. Closing an application must not leave live handles capable of dereferencing expired storage.

### Business relationships

The application owns the business context, not a GUI-style destruction tree.

```text
Application
├── Haus
│   └── Wohnung
├── Mieter
├── Mietvertrag ── refers to Wohnung and Mieter
├── Miete       ── refers to Mietvertrag
├── Zahlung     ── allocated to receivables
├── Rechnung / Kosten
└── Zaehler / Zaehlerstand / Abrechnung
```

A Wohnung belongs to a Haus; a Mieter is independent of any specific Wohnung. A Mietvertrag connects parties and rented units and preserves their relevant history. Other relationships, including building-level meters and cost allocation, must be specified when implemented. Model business relationships with typed references, not forced inheritance or unconditional ownership cascades.

### Business rules and calculations

Core is the authoritative place for validation, acceptable state transitions, relationship checks, billing calculations and domain-level transaction decisions. Frontends and concrete backends must not contain alternative implementations of these rules. Database constraints may provide additional protection but cannot replace Core validation.

Use decimal fixed-point types for monetary values and suitable exact representations for quantities. Specify units, precision, rounding and date/period rules before implementing financial calculations. Accounting and billing must be reproducible, and posted historical records must not be silently rewritten.

### Transactions

Business operations affecting multiple entities must be atomic. Expose explicit transaction support when justified, with consistent behavior for Memory and persistent backends. A failed operation must not leave partially committed state. Define transaction ownership, isolation, nesting policy, visibility of pending changes and error handling before exposing transaction methods. Save is an entity-level operation; when part of an explicit transaction, it must not independently commit that transaction. Rollback must restore the logical state and define the validity of affected handles.

Prefer one application owner task initially. Concurrent mutation or multi-user access is not assumed safe until an explicit concurrency contract and tests exist.

## 6. Backend — Replaceability

Define a small, strongly typed, application-owned storage contract in IMO.Backend. Use Ada limited interfaces, abstract operations and dispatching where a genuine substitution point is needed.

- Memory is the default backend, using standard Ada containers or equally simple Ada structures.
- SQLite is a planned optional local persistent implementation.
- PostgreSQL or other storage systems may follow if justified.
- A mock/fault-injection implementation may be used for testing.

A backend stores and retrieves typed business data and provides the storage-level atomicity required by the contract. It does not decide business policy. Prefer typed operations over arbitrary table names, field names, SQL strings or untyped payloads. Keep contract data types free of dependencies on Public handle internals, Core services and concrete backends. No circular package dependencies.

Only the application composition/configuration boundary and backend extensions may need to know a concrete implementation. Ordinary clients should be able to use App.Create with Memory or explicitly configure another backend without changing business operations. Runtime backend selection at application creation is the intended direction, unlike NAT's build-selected native driver. Changing backend on a live application is not promised.

Define ownership of backend resources, connection and transaction lifetimes, errors, identity and query semantics before implementing a persistent backend. Durable commits, migrations and recovery belong to persistent storage implementations. All conforming backends must preserve the same documented business semantics; backend-specific limitations must be explicit, not silently ignored.

## 7. Frontend — Usability

A frontend is a client of the application, not a dependency of it and not a storage backend.

- GUI: use NAT's public API for native desktop interaction.
- CLI: invoke the same business operations from a terminal.
- API: expose workflows through appropriate request/response interfaces.

Keep business validation and calculations in Core. A frontend may perform presentation-level validation, format values and coordinate workflows, but it cannot bypass the Public API to write business data directly. An executable's composition root may configure backend and frontend together. No frontend or NAT imports from the independent application library.

## 8. Consistency across ADX applications

IMO and WAWI should share conventions, not a dependency on each other.

| IMO | WAWI |
| --- | --- |
| IMO.Application | WAWI.Application |
| IMO.Haeuser | WAWI.Artikel |
| IMO.Mietvertraege | WAWI.Auftraege |
| IMO.Core | WAWI.Core |
| IMO.Backend.Memory | WAWI.Backend.Memory |

Both use the same logical source organization, typed API style, identity/lifetime conventions, storage contracts and optional frontends. Each defines its own business rules and storage contract. Extract shared utility libraries only after real duplication has been demonstrated. Do not build a speculative ERP framework or introduce a dependency on WAWI.

## 9. Language, verification and evolution

Target Ada 2012 and GNAT/GPRbuild. Prefer standard Ada and keep foreign interfaces isolated. Use contracts to clarify meaningful invariants, but enforce essential integrity checks even when assertions are disabled. Keep lifecycle and resource ownership explicit; use controlled types where they solve a real ownership problem.

Develop executable examples using the Public API and shared backend conformance tests. Verify independent application instances, identity and handle lifetimes, invalid relationships, save/delete semantics, exact calculations, transactions, rollback and error paths. Run relevant tests with assertions enabled and disabled. A build alone is not evidence of correctness.

Develop in small vertical increments: application foundation and Memory; houses and apartments; tenants and leases; rent and payments; costs and invoices; meters and consumption; billing; persistent storage; optional frontends. Build the first useful business slice before generalizing the storage contract. Introduce each abstraction only when it has a concrete purpose.

Before 1.0, refine the API deliberately. After 1.0, preserve documented source compatibility where practical. Update this document and tests when architectural decisions change.

This is the initial design baseline, not an inventory of implemented features. API sketches are illustrative and have not been compiled. Detailed business schemas, identifier representation, resource ownership and transaction protocols remain to be designed and verified. No implementation is included in this initial documentation revision.

## 10. Design review question

**Can Ada express this requirement directly, or do we really need another abstraction?**

Choose the simplest design that preserves correctness, independence and a clear public API.
