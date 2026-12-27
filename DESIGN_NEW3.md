# IMO — Combined Architecture

> Simple by design. Safe by construction. Built to last.

Status: proposed design, not implemented or compiler-verified. Combines DESIGN_NEW.md, DESIGN_NEW2.md and DESIGN_EMD.md. Existing implementation and AGENTS.md remain authoritative until migration is approved.

## 1. Principles

Build a property management application, not an application framework. Use business packages, records, vectors and a reliable database interface. Retain a small reusable object foundation where it removes real repetition. Keep inheritance shallow and prefer composition to additional inheritance. Introduce abstractions only for concrete needs.

## 2. Package organization

```text
IMO
  Application
  Types
  Errors
  Objects
    Generic_Objects
  Properties
  Buildings
  Units
  Tenants
  Leases
  Metering
    Metertypes
    Building_Meters
    Unit_Meters
    Readings
  Accounting
  Payments
  Billing
  Reports
  Storage
    Memory
    SQL
```

No mandatory Public, Model or Core layers. Each business package owns its records, vectors, business operations and object-specific behavior. Private child packages may be introduced when justified. NAT and DB remain independent libraries. The exact metering child package names must be reconciled with existing entities during migration.

## 3. Object foundation

```text
Object_Type
  Generic Entity_Type (one instantiation per record type)
    Property_Type / Building_Type / Unit_Type / ...
```

The concrete types are independent siblings, not a hierarchy of business relationships. A Building is not a subtype of Property.

Use the abstract tagged limited root and private generic implementation from DESIGN_NEW.md. The root owns common lifecycle state and class-wide template operations. The generic owns typed record data and implements private CRUD hooks. Concrete entities supply business-specific creation and field access.

```ada
type Object_Type is abstract tagged limited private;

procedure Open
  (Item : in out Object_Type'Class; Id : Id_Type);
procedure Save (Item : in out Object_Type'Class);
procedure Delete (Item : in out Object_Type'Class);
procedure Reload (Item : in out Object_Type'Class);
procedure Reset (Item : in out Object_Type'Class);
function Get_Id (Item : Object_Type'Class) return Id_Type;

type Object_State_Type is (Unbound, New_Object, Clean, Modified);
```

Private abstract primitive hooks implement the variable parts of template methods. The generic delegates to the authoritative business operations. No duplicate validation or persistence logic. Keep generic instances and editable object data private. Verify Ada private extensions, dispatching, visibility and forwarding operations with GNAT before adoption. Class-wide operations are not inherited primitives.

Create produces New_Object; Open produces Clean; changing a clean object produces Modified; successful Save or Reload produces Clean; successful Delete or Reset produces Unbound. Failed operations preserve local data and state. Reset discards local data without deleting persisted records. Reload requires a saved identity. No automatic Save on finalization. Retain session validity checks to prevent stale objects from writing into a newly opened database.

## 4. Records and objects

Each business package exposes plain records and native Ada vectors for data processing and a limited object API for editing. Both access paths use the same authoritative business validation and storage operations.

Illustrative object usage:

```ada
Property.Create;
Property.Set_Name ("Sonnenhof");
Property.Save;

Building.Create (Property);
Building.Set_Name ("Haus A");
Building.Save;
```

Illustrative record usage:

```ada
Properties := IMO.Properties.Get_List;

for Property of Properties loop
   Put_Line (To_String (Property.Name));
end loop;
```

Record-based Save, Get and Delete may also be exposed when useful, without bypassing validation. Keep existing record and vector naming where practical. Preserve existing public object calls where possible. Exact identity typing and any API changes require review; do not silently change existing ID types.

## 5. Application and storage

One explicitly initialized global application and one active database connection. No mandatory Application_Type context parameter, connection instances or transaction objects. Keep initialization, shutdown, session checks and owner-task policy small and explicit.

```ada
IMO.Application.Initialize ("immobilien.db");
Property.Create;
Property.Set_Name ("Sonnenhof");
Property.Save;
IMO.Application.Shutdown;
```

This initialization signature is illustrative; preserve existing entry points where practical.

Retain genuine native Memory storage using Ada containers and optional SQL storage. Prefer small typed storage packages and shared generic implementations where repetition warrants them. Avoid the large runtime backend interface if static GPR selection can replace it without losing required behavior. No runtime backend switching requirement. No mandatory separate Core or Model packages. Resolve record visibility and storage dependencies in a minimal prototype rather than introducing a new framework.

## 6. Database interface

Reuse the existing Adx.MySQL and Adx.SQLite approach described in DESIGN_EMD.md. The developer reports compatible Database_Vector interfaces; SQLite source equivalence still needs verification.

```ada
type Database_Array_Type is
  array (Natural range <>) of Unbounded_String;

package Database_Vector is new
  Ada.Containers.Indefinite_Vectors
    (Index_Type => Positive,
     Element_Type => Database_Array_Type);

subtype Database_Vector_Type is Database_Vector.Vector;

function DB_INSERT (Query_String : String) return Long_Integer;
function DB_SELECT (Query_String : String) return Database_Vector_Type;
procedure DB_UPDATE (Query_String : String);
procedure DB_DELETE (Query_String : String);
procedure DB_CREATE (Query_String : String);
function DB_ENCODE (Query_String : String) return String;
```

Use a common result type if both drivers need to exchange values. Retain SQL strings, driver-specific encoding, global connection and reliable native resource cleanup. No mandatory prepared statements or explicit transaction API. IDs are stored as integers; other fields as strings; empty fields are empty strings, not SQL NULL. Business code retains strongly typed values and exact decimal fixed-point arithmetic.

Correct escaping of untrusted values and trusted SQL identifiers are essential. Multiple separate writes are not guaranteed atomic without transactions. Do not claim concurrency safety without verifying synchronization. Define canonical numeric and date encodings; numeric ordering and comparisons of stored strings need explicit handling. Existing SQLite data must be preserved or explicitly migrated if its representation changes.

## 7. Implementation direction

Start with Properties, Buildings and Units. Verify the small object/generic foundation, shared record operations, business validation, native Memory storage and existing SQL compatibility. Test lifecycle, stale sessions, failure behavior, relationship integrity, exact values and persistence with assertions enabled and disabled. Preserve existing tests and GUI behavior where applicable.

Before implementation, create a backup branch and continue development on main. Keep previous design documents unchanged as references. Update authoritative design and development instructions only when adoption is approved.

No ORM, deep inheritance, factory registry, dependency injection framework, automatic persistence, speculative interfaces or mandatory extra layers. The goal is simple, modular, idiomatic Ada with a stable and understandable object foundation.
