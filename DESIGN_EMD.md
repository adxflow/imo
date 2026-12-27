# EMDServer — Existing Ada Architecture

> Simple packages, records, vectors and a reliable database interface.

Status: reference architecture for IMO, based on the supplied EMDServer source archive. This document describes the existing approach separately from proposed changes. It does not replace DESIGN.md, DESIGN_NEW.md or DESIGN_NEW2.md.

## 1. Architecture

EMDServer organizes functionality into Ada packages, combining business modules with shared database access and technical libraries.

```text
HTTP / Application controllers and models
                 |
Business packages
                 |
Adx.Database (typed records and queries)
                 |
Adx.Mysql.Database (SQL strings and result vectors)
                 |
Native MySQL
```

Selected source directories:

```text
src/
  app/
  art/
  bestand/
  database/
  export/
  inventur/
  kasse/
  lib/
  mysql/
  report/
  server/
  statistik/
  ticker/
  verwahrung/
  zeitwert/
```

This is a selected overview, not an exhaustive source inventory.

## 2. Business data

Business data is represented by ordinary Ada records. Packages define their own types, standard containers and operations. No universal entity inheritance hierarchy is required.

A shortened example from Adx.Database.Artikel:

```ada
type Artikel_Record_Type is record
   ARTIKEL_ID : Long_Integer := 0;
   KURZNAME   : Unbounded_String := To_Unbounded_String ("");
   ARTNUM     : Long_Integer := 0;
   MENGE_AKT  : Menge_Type := 0.0;
   EK_PREIS   : Betrag_Type := 0.0;
end record;

package Artikel_Vector_Container is new Indefinite_Vectors
  (Index_Type   => Positive,
   Element_Type => Artikel_Record_Type);

subtype Artikel_Vector_Type is Artikel_Vector_Container.Vector;

function Get_Artikel_List return Artikel_Vector_Type;

function Get_Artikel_From_Artikel_Id
  (Artikel_Id : Long_Integer) return Artikel_Record_Type;
```

The actual package also contains specialized queries, sorting, business predicates, account selection and printing operations. Ada fixed-point types represent monetary amounts and quantities in application code.

## 3. Database interface

The existing Adx.Mysql.Database specification defines a small SQL-string interface:

```ada
with Ada.Strings.Unbounded;
with Ada.Containers.Indefinite_Vectors;
use Ada.Strings.Unbounded;

package Adx.Mysql.Database is

   type Database_Array_Type is
     array (Natural range <>) of Unbounded_String;

   package Database_Vector is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Database_Array_Type);

   subtype Database_Vector_Type is Database_Vector.Vector;

   function DB_INSERT (Query_String : in String)
     return Long_Integer;

   function DB_SELECT (Query_String : in String)
     return Database_Vector_Type;

   procedure DB_UPDATE (Query_String : in String);
   procedure DB_DELETE (Query_String : in String);
   procedure DB_CREATE (Query_String : in String);

   function DB_ENCODE (Query_String : in String)
     return String;

end Adx.Mysql.Database;
```

A query returns a vector of rows, each represented by an array of unbounded strings. Typed business packages convert database values into their own record fields.

The developer reports that the existing SQLite implementation has an identical Database_Vector interface. Its source was not included in the inspected archive, so equivalence has not been independently verified.

## 4. Principles to retain for IMO

- Organize by business functionality.
- Use ordinary records and Ada vectors for business data and query results.
- Keep database access small and direct.
- Use one active database connection rather than mandatory application context objects.
- Use SQL strings and the existing encoding interface rather than requiring prepared statements.
- Do not introduce a public transaction abstraction as a prerequisite.
- Store IDs as integers and other database fields as strings; represent empty fields as empty strings rather than SQL NULL.
- Retain strongly typed Ada values and decimal fixed-point arithmetic in business code.
- Ensure reliable release of native resources.
- Introduce abstractions only when they solve a concrete problem.

These are agreed directions for IMO, not claims that every existing EMDServer table follows the same storage convention.

SQL string construction must use correct driver-specific escaping and trusted identifiers. The absence of an explicit transaction API means that multiple writes are not automatically atomic as a group. Native resource cleanup and encoding behavior should be verified before reuse.

## 5. Possible IMO organization

```text
IMO
  Application
  Types
  Properties
  Buildings
  Units
  Tenants
  Leases
  Metering
  Accounting
  Payments
  Billing
  Reports
  Storage
```

Use the existing MySQL and SQLite implementations as candidates for a small shared database library. If both drivers need to exchange result values, define the common row and vector types once rather than creating incompatible generic instances.

The optional small object foundation discussed in DESIGN_NEW.md (abstract object type, generic implementation, template methods and dirty tracking) can coexist with this business-oriented package organization. Records and vectors remain natural for reports and calculations. Object and record access should share authoritative persistence and validation operations. This is a proposed combination, not a feature of the inspected EMDServer packages.

## 6. Scope

Reference sources: emdserver.zip, especially src/database/adx-database-artikel.ads and src/mysql/adx-mysql-database.ads, and the archive directory structure.

This is an architectural reference, not a complete source audit. SQLite compatibility, native cleanup, synchronization and SQL encoding require further inspection. No code has been changed or compiled as part of this document.
