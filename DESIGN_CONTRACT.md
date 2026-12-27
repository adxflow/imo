# IMO — Contract-driven object architecture

First approved migration step from [DESIGN_AWS.md](DESIGN_AWS.md), [DESIGN_NEW2.md](DESIGN_NEW2.md) and [CONTRACT_DESIGN.md](CONTRACT_DESIGN.md). The existing application, Model, business Core, storage interface and optional frontend remain separate. This change replaces only the repeated Public object lifecycle. Further package consolidation and independent database library work are separate decisions.

## Object hierarchy

```text
IMO.Object_Type (abstract tagged limited private)
├── IMO.Properties.Property_Type
├── IMO.Buildings.Building_Type
├── IMO.Units.Unit_Type
├── IMO.Metertypes.Metertype_Type
├── IMO.Building_Meters.Building_Meter_Type
├── IMO.Unit_Meters.Unit_Meter_Type
├── IMO.Building_Meter_Readings.Building_Meter_Reading_Type
└── IMO.Unit_Meter_Readings.Unit_Meter_Reading_Type
```

Open, Save, Delete and Get_Id are concrete primitive template methods; the abstract hooks Stored_Id, Do_Open, Do_Save and Do_Delete are explicitly overridden by each entity. Ada requires abstract primitives of a public abstract type to be declared visibly (RM 3.9.3(10)); the hooks require an indefinite limited private Lifecycle_Key with no public constructor, so ordinary callers cannot bypass the template methods. Concrete overrides remain in the private parts. The shared lifecycle is in imo.ads/adb; Core remains the only authority for business rules, required parents and stored identities. The old IMO.Objects generic is removed. No additional generic or duplicate record is introduced.

Create remains entity-specific and typed. The private root Prepare_Bind helper checks that the object is unbound and obtains the current application session; Open uses the same helper. Create publishes the session only after the parent checks and record initialization succeed. A Building requires a saved Property; a Unit requires a saved Building. List types and their detached records are unchanged. No object is automatically saved or deleted at scope exit.

## Contracts

| Operation | Entry | Normal result |
| --- | --- | --- |
| Create | Unbound object, initialized application, valid saved parent(s) if required | Current object, No_Id |
| Open | Unbound object, initialized application, existing entity ID | Current object with requested ID |
| Save | Current object, valid business data | Current saved object; existing identity retained |
| Delete | Current saved object, no prohibited references | Unbound object, cleared record |
| Get_Id | Current object | Assigned ID or No_Id for a draft |

The class-wide preconditions describe object-state requirements and preserve the State_Error category. The executable checks enforce the same requirements regardless of assertion policy. Core continues to report Data_Error and Not_Found for invalid business values, parents, references and missing records. Preconditions do not query storage or replace Core rules. Postconditions describe normal completion only. A contract failure is not a storage rollback.

Session is stored once in the base, and Data.Id once in the concrete record. No_Session implies No_Id (class-wide invariant). A stale object is still structurally valid but must not be used for identity or persistence operations. Is_Unbound, Is_Current, Is_Saved and Has_Valid_State are side-effect-free state observers. Is_Saved means the handle has an assigned ID in the current session, not that the entity still exists in storage. Local field access, list snapshots and scope exit retain their previous semantics.

The universal strongly typed Id_Type is declared in the small pure IMO_Identity package. Both IMO.Id_Type and IMO.Model.Types.Id_Type denote subtypes of that exact type; IMO.Types remains the Model.Types package alias and preserves its operators. The independent declaration avoids a root/child dependency and duplicate directly visible operators in the child packages. The numeric range, No_Id value and stored representation are unchanged.

## Dependencies and verification

No change to the typed storage interface, SQL drivers, schema, native GUI or executable composition is intended. The existing Public method calls remain the same. The root specification has no physical backend or GUI dependency; its body coordinates the existing Core session checks. The existing enabled-assertions build is intended to check the class-wide operation contracts. The structural invariant uses a class-wide observer to avoid converting back to a class-wide view within the invariant itself. Calls to Get_Id in postconditions are explicitly dispatching.

The object API regression suite exercises class-wide dispatch, the structural invariant, unbound/new/current/saved/stale states, failed Open/Save/Delete, identity stability and local data after Delete. These checks use explicit test conditions, so they also run with assertions disabled. Before declaring this migration verified, run:

```sh
./tests/run.sh
./tests/run-sqlite.sh
./tests/run-gui.sh
```

The GNAT compiler, GPRbuild and SQLite development library are needed for the complete regression run. Do not claim compiler or backend conformance without those results.
