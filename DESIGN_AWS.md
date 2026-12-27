# IMO — AWS-inspired Application Architecture

> Simple by design. Safe by construction. Built to last.

**Status:** architecture proposal, not implemented or compiler-verified. This combines the business-oriented organization of [DESIGN_NEW2.md](DESIGN_NEW2.md) with the Ada object patterns examined in [Ada Web Server (AWS)](https://github.com/AdaCore/aws). It also builds on the simplicity of [DESIGN_EMD.md](DESIGN_EMD.md), the object experiments in [DESIGN_NEW3.md](DESIGN_NEW3.md), and the existing IMO and NAT implementations. The initial object-contract migration has been approved; see [DESIGN_CONTRACT.md](DESIGN_CONTRACT.md) for the implemented source change and its verification requirements. The remaining package/storage reorganization is still a proposal. DESIGN.md and AGENTS.md are authoritative.

## 1. Design principles

- The Public API is the application from the developer's perspective: a stable, typed business contract.
- Organize packages by business capability rather than requiring a Public, Model, Core and Backend copy of every entity.
- Use abstract tagged limited private types where polymorphic business objects are useful; keep value types and snapshots as ordinary records and vectors.
- Use Ada child packages, private children, private types and private with clauses to hide implementation dependencies.
- Keep inheritance shallow and meaningful. Do not equate business relationships with inheritance.
- Keep business validation authoritative regardless of storage or frontend.
- Use genuine native Memory storage by default. Databases and frontends remain optional.
- Prefer Ada language features over additional framework mechanisms. Introduce generics and other abstractions only for demonstrated duplication or substitution.
- Keep IMO, WAWI, NAT and the database library independent. Share conventions before sharing implementation.

## 2. Architectural organization

```text
             GUI (NAT) / Web (AWS) / CLI
                           |
                      Public API
                           |
              IMO business packages
           Properties / Buildings / Units
          Tenants / Leases / Metering / ...
                           |
           Private business implementation
         Validation / lifecycle / records
                           |
                       IMO.Storage
                    /       |       \
                 Memory   SQLite    MySQL
```

Arrows represent permitted high-level dependencies, not mandatory package layers. The Public API and business implementation are parts of the same business modules. The frontend knows IMO; IMO does not depend on the frontend. Storage does not implement business policy.

Illustrative target directory structure:

```text
imo/
├── src/
│   ├── core/
│   │   ├── imo.ads
│   │   ├── imo-types.ads
│   │   ├── imo-application.ads / adb
│   │   ├── imo-objects.ads / adb       (only proven shared behavior)
│   │   ├── imo-properties.ads / adb
│   │   ├── imo-properties-local.ads / adb
│   │   ├── imo-buildings.ads / adb
│   │   ├── imo-buildings-local.ads / adb
│   │   ├── imo-units.ads / adb
│   │   ├── imo-units-local.ads / adb
│   │   └── ...
│   ├── storage/
│   │   ├── imo-storage.ads
│   │   ├── imo-storage-memory.ads / adb
│   │   ├── imo-storage-sqlite.ads / adb
│   │   └── imo-storage-mysql.ads / adb
│   └── frontend/
│       ├── gui/
│       ├── web/
│       └── cli/
├── vendor/
├── examples/
├── tests/
├── docs/
├── imo.gpr
└── shared.gpr                        (if common build settings warrant it)
```

Forthcoming business packages include IMO.Tenants, IMO.Leases, IMO.Metering, IMO.Accounting, IMO.Payments, IMO.Billing and IMO.Reports. Do not create unused package stubs. Preserve the existing separate building and unit meters and readings; assess naming and grouping before migration.

A business package owns its contract and behavior. Its private implementation may contain local data, direct validation, or private children for larger sets of rules and queries. The directory named core contains both public business specifications and their bodies; the term does not require the old IMO.Core namespace.

## 3. What to learn from AWS

AWS uses ordinary Ada package hierarchies, abstract and concrete types, class-wide operations, private dependencies, standard containers, generics and selectable build implementations.

| AWS reference | IMO application |
| --- | --- |
| [AWS.Resources.Streams](https://github.com/AdaCore/aws/blob/master/src/core/aws-resources-streams.ads) | Abstract limited tagged contract with required and default operations |
| [AWS.Resources.Streams.Memory](https://github.com/AdaCore/aws/blob/master/src/core/aws-resources-streams-memory.ads) | Concrete private extension implementing the contract |
| [AWS.Resources.Streams body](https://github.com/AdaCore/aws/blob/master/src/core/aws-resources-streams.adb) | Common class-wide behavior using dispatching operations; construction of concrete implementations |
| [AWS.Net](https://github.com/AdaCore/aws/blob/master/src/core/aws-net.ads) and [AWS.Net.Std](https://github.com/AdaCore/aws/blob/master/src/core/aws-net-std.ads) | Shared private resource state and concrete overrides |
| [AWS.Server](https://github.com/AdaCore/aws/blob/master/src/core/aws-server.ads) | Stable limited private type and hidden implementation dependencies |
| [AWS.Utils](https://github.com/AdaCore/aws/blob/master/src/core/aws-utils.ads) | Protected synchronization and limited controlled resource cleanup |
| [AWS src.gpr](https://github.com/AdaCore/aws/blob/master/src/src.gpr) | Alternative implementations selected by project Naming attributes and optional source sets |

Adopt the patterns, not the size or specialized networking architecture of AWS. Abstract types, interfaces, concrete tagged types and plain records all have their place. No upstream source is copied by this proposal. Direct reuse of code must be reviewed for the specific file's license, including applicable GPL and runtime exceptions, and documented with provenance. AWS is also a possible independent Web frontend dependency, not an IMO core dependency.

## 4. Public business objects

The following abbreviated Building specification illustrates the target contract. It is not a complete compilable package. For example, its final field list, list API and concrete hook signatures must be completed and checked in an Ada prototype.

```ada
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;

package IMO.Buildings is

   type Building_Type is abstract tagged limited private;

   procedure Create
     (Item     : in out Building_Type'Class;
      Property : Property_Type'Class);

   procedure Open
     (Item : in out Building_Type'Class;
      Id   : Id_Type);

   procedure Save   (Item : in out Building_Type'Class);
   procedure Delete (Item : in out Building_Type'Class);

   function Get_Id
     (Item : Building_Type'Class) return Id_Type;

   function Get_Property_Id
     (Item : Building_Type) return Id_Type is abstract;

   function Get_Name
     (Item : Building_Type) return String is abstract;

   procedure Set_Name
     (Item : in out Building_Type;
      Value : String) is abstract;

private

   type Building_Type is abstract tagged limited record
      Id      : Id_Type := No_Id;
      Session : Session_Type := No_Session;
   end record;

   procedure Do_Create
     (Item : in out Building_Type;
      Property_Id : Id_Type) is abstract;

   procedure Do_Open
     (Item : in out Building_Type;
      Id   : Id_Type) is abstract;

   procedure Do_Save
     (Item : in out Building_Type;
      Id   : out Id_Type) is abstract;

   procedure Do_Delete
     (Item : in out Building_Type) is abstract;

end IMO.Buildings;
```

The example assumes the common session type is available privately from the application root, as it is in the existing IMO. Exact visibility of inherited private primitives and class-wide calls is a compiler-verification task.

The public class-wide operations are non-dispatching template methods, not overridable primitives. They perform common checks and call private dispatching hooks; the concrete implementation supplies what varies. They must update identity and session only after a successful operation. Business validation must be shared, not reimplemented independently in each hook. Required relationship parameters are class-wide so they are not competing controlling entities.

```text
IMO.Buildings.Building_Type (abstract)
        |
        +-- shared identity and session
        +-- public lifecycle operations
        +-- abstract business field operations
        +-- private implementation hooks
        |
        +-- IMO.Buildings.Local.Building_Type (concrete)
              +-- editable business data
              +-- concrete overrides
              +-- authoritative business operations and typed storage
```

The Local child extends the abstract type with private data. Ada child bodies and private parts can use the ancestor's private declarations according to Ada visibility rules. Use explicit overriding indicators. Do not duplicate identity fields in the editable object merely because storage records also contain identities; construct the detached snapshot from the authoritative object identity when needed.

Separate abstract business roots are the initial proposal. A common abstract IMO.Objects.Object_Type or private generic is optional if a vertical slice demonstrates that it removes real duplication without obscuring behavior. Existing IMO.Objects generic reuse is a useful starting point. Do not require an object inheritance hierarchy for every entity or value.

## 5. Construction and compatibility

An abstract type cannot be directly instantiated. The existing declaration of a concrete IMO.Buildings.Building_Type would therefore need deliberate adaptation.

Two alternatives are available:

1. Expose a concrete private extension through IMO.Buildings.Local and declare a Local.Building_Type. Ordinary business operations then use the parent contract.
2. Keep Local private and expose a small class-wide construction function (for example New_Building returning Building_Type'Class) if hiding implementation selection from clients is more useful. Ada limited result construction must be verified; do not introduce a factory registry or raw pointer ownership framework.

In the second alternative a client could use:

```ada
Building : Building_Type'Class := New_Building;
```

The normal object workflow remains:

```ada
Building.Create (Property);
Building.Set_Name ("Haus A");
Building.Save;
```

The abstract declaration changes source compatibility even though ordinary method names remain. Prefer explicit concrete construction for the initial prototype and add a single construction function only if it provides a genuine benefit. If complete compatibility with existing object declarations is necessary, keep the current concrete public type and place the abstract implementation behind it, rather than pretending abstract types can be instantiated. Choose one construction policy after testing, not all alternatives at once.

Do not create SQLiteBuilding, MySQLBuilding and MemoryBuilding classes. Local business objects work with the selected storage implementation. Only a genuinely different business access mechanism, such as a future remote service, may justify another concrete child. Such a future child would also have to honor the list/query, validation and application context contracts.

## 6. Records, lists and stable data boundaries

Keep detached business records and standard Ada vectors for listing, processing, importing and reporting. Use names such as Building_Record_Type, Building_Vectors and Building_List_Type. Retain the uniform Load, Clear, Count, Is_Empty and native for-of iteration API.

A public Building_Record_Type represents a documented business snapshot; it is not a reference to a database row, an editable handle or the entire internal storage schema. Do not make the public type an alias of storage-owned data. Reuse that public record internally when its meaning and fields are identical. Introduce a private persistence record and explicit conversion only when the representations actually differ.

The public contract is source-oriented: internal implementations and native database libraries may change without requiring a redesign of client calls. Public record fields and public type declarations are themselves API commitments; privacy is not a promise of binary compatibility or of recompilation-free Ada changes.

A list is a detached snapshot. Loading replaces it only after successful retrieval; changing or clearing the list never writes to the store. Filters accept appropriate business identities or typed parents, and validate them against current storage. Retain the simple object API for edits. An additional data-oriented write API is not mandatory; if introduced, it must share all validation and write rules.

## 7. Business integrity and object lifetime

Maintain the current domain semantics, including saved parents, immutable parent assignment after insertion, nonblank names, positive unit area and restricted deletion while referenced. Preserve the separate metering entities and the existing date, reading and dependency rules.

State can be derived from identity and session:

| Session | Id | Meaning |
| --- | --- | --- |
| No_Session | No_Id | Unbound |
| Current | No_Id | New object |
| Current | Assigned | Existing object |
| Old | Any | Stale object |

Create and Open bind unbound objects. Save inserts or updates explicitly; Delete removes an existing entity when permitted and resets its handle on success. Failure must not publish incomplete local state or invalid identity. Use an original-data copy for modification tracking only if a real editor/workflow needs it. Finalization, if needed, releases resources; it does not save or delete business data.

Validate required parents at Create and again at Save. A public client cannot bypass business validation through storage, or through a private hook. Keep essential checks active even when compiler assertions are disabled. Relationship checks and writes must remain consistent under the documented concurrency/atomicity policy.

## 8. Application and storage

Unlike the clean-slate DESIGN_NEW2 proposal, keep the existing explicitly initialized default application context and universal Id_Type initially:

```ada
IMO.Application.Initialize;
-- Use business objects and lists.
IMO.Application.Shutdown;
```

No mandatory application instance parameter, connection object, new typed ID hierarchy or public transaction object. Reconsider them only if requirements justify a change. One active context and existing session semantics remain the starting point.

IMO.Storage is an internal typed boundary with native Memory and optional SQLite and MySQL implementations. Its exact decomposition is a prototype decision. Prefer small typed record operations and existing private generics for Find, Save, Get and Delete. Use static GPR selection, including Naming when appropriate, if runtime switching is unnecessary and existing behavior can be preserved. Otherwise retain the existing runtime substitution boundary. Both approaches must isolate optional dependencies from the default Memory build.

Dependency rule: Storage can use independent snapshot/value declarations; public business specifications must not depend on concrete Storage implementations. Business bodies or Local bodies call typed storage operations. Storage never calls business write operations or depends on editable object internals. If a mutual dependency would arise, extract the smallest independent value declaration rather than introducing a framework or circular package dependencies.

The separate DB library is the place for native connections, query handling, synchronization and resource release. Reuse the working SQLite implementation while evaluating the existing ADX database-vector approach in DESIGN_EMD.md. No database representation, driver or SQL migration is implied by this proposal. Preserve exact decimal/date representations, data, and validated atomic writes. No mandatory explicit public transaction API, but multi-entity financial operations must have defined atomic behavior. A protected guard can serialize shared access where justified; the entire check-and-write sequence must be protected where required, not just individual driver calls. Do not claim concurrent use is safe before verifying it.

## 9. Comparison with previous designs

| Area | DESIGN.md | DESIGN_NEW2.md | DESIGN_AWS.md |
| --- | --- | --- | --- |
| Organization | Horizontal layers | Business modules | Business modules with child implementations |
| Public editing | Concrete limited objects | Plain records and package operations | Abstract limited business contracts and concrete extensions |
| Data processing | Shared Model records/vectors | Records/vectors | Stable snapshot records/vectors |
| Business rules | Entity Core packages | Business modules | Business modules/private implementation |
| Application | Default context | Explicit instances | Default context initially |
| Identity | Universal ID | Entity-specific derived IDs | Universal ID initially |
| Inheritance | Backend interfaces | Selective resources | Selective business and resource abstractions |
| Storage | Replaceable typed backend | Typed persistence | Typed private Storage, static or runtime selection |
| Frontend | Optional | Optional | Optional |
| Common foundation | Existing generics | Selective generics | Selective class-wide methods and private generics |

DESIGN_NEW2 supplies the structural foundation, AWS the object and encapsulation patterns, EMDServer the simple record/vector approach and NAT the public API style. The proposal does not import every DESIGN_NEW2 decision, in particular explicit instances, distinct ID types and mandatory transaction objects.

## 10. Adoption and verification

1. Preserve the existing baseline and create a backup branch before an approved implementation migration. Continue on main by agreement.
2. Prototype Property/Building first, including class-wide Create, Open, Save, Delete, private hooks, concrete construction, record snapshots and typed relationships. Compare clarity and code volume with the current IMO implementation.
3. Compile with GNAT/Ada 2012 to verify private extensions, visibility, overriding, class-wide limited construction and prefixed calls. Decide construction and common-state ownership before generalizing.
4. Retain all current business behavior and storage compatibility, including IDs, stale sessions, failure behavior, relationship validation, lists and SQLite reopen. Keep old data readable or plan an explicit tested migration.
5. Verify the default dependency-free Memory build, optional SQLite build, and the NAT frontend without introducing GUI dependencies into the core. Run existing Memory, SQLite and GUI tests with assertions enabled and disabled; add tests for the new contract.
6. Only after a successful pilot and explicit approval, move the other implemented entities in small steps and update DESIGN.md, AGENTS.md and README.md to reflect the adopted architecture.

This document is a design reference, not a migration commitment. No application source files, existing design documents, build scripts, branches or dependencies are changed by adding it.

**Design question:** Can Ada express the requirement directly, with fewer packages and a stable business contract?
