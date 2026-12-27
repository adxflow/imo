# Database Design

Status: proposed target architecture, not yet implemented.

## Goals

A small, Ada-idiomatic, reusable SQL driver layer, following the design philosophy of NAT and IMO. Keep domain logic, public entity APIs, models and GUI independent of native database libraries. Preserve generic SQL_Storage and typed record mappings. SQLite is the first driver; MySQL and PostgreSQL are possible future drivers.

## Architecture

```text
IMO Public API / Core
        |
IMO.Backend (abstract interface)
        |
IMO.Backend.SQL
        |
SQL_Storage (generic) / SQL_Values / record mappings
        |
SQL_Drivers
  Connection_Type / Statement_Type / Transaction_Type
        |
SQLite native driver (future: MySQL, PostgreSQL)
```

## Abstract base types

Use abstract tagged limited controlled types rather than pure interfaces where state and behavior are shared. Interfaces remain appropriate for contracts without shared state.

Illustrative Ada declarations (not a finalized compilable API):

```ada
type Connection_Type is abstract
  new Ada.Finalization.Limited_Controlled with private;

type Statement_Type is abstract
  new Ada.Finalization.Limited_Controlled with private;

type Transaction_Type is
  new Ada.Finalization.Limited_Controlled with private;
```

Connection owns common synchronization, lifecycle state and native connection resources through the concrete driver. Statement owns a separate native prepared statement and its cursor state. Transaction owns an exclusive connection reservation and transaction lifecycle. Objects are limited, with explicit ownership rather than copyable shared handles or general reference counting.

## Template method pattern

Public class-wide operations enforce common state checks, synchronization and cleanup, then dispatch to private abstract native hooks. Class-wide wrappers are nonprimitive operations and cannot be overridden by drivers.

| Common layer | Native driver |
| --- | --- |
| Connection state and lifecycle | Native handles and C bindings |
| Connection reservation and synchronization | Native open, close and execute |
| Statement lifecycle and state checks | Native prepare, bind, step, read, release |
| Transaction lifecycle | Native begin, commit, rollback |
| Common error contract | Native error translation |
| Resource ownership | Driver-specific SQL dialect and capabilities |

Suggested hook names: Native_Open, Native_Close, Native_Execute, Native_Prepare, Native_Release, Native_Begin, Native_Commit, Native_Rollback. Exact signatures remain to be designed. Avoid relying on dispatch from a parent-only finalization view; concrete cleanup and common finalization must be explicitly coordinated.

## Synchronization and lifetime

- A protected synchronization object belongs to each connection, not to the SQL backend package globally.
- Protected actions manage reservation state only; potentially blocking native database calls execute outside protected actions.
- A reservation covers the complete logical operation, including prepare, bind, step, read and release. A write transaction reserves the connection until commit or rollback, including ID allocation and affected-row checks.
- Statements inside a transaction use its existing reservation (e.g. an explicit transaction/lease token), not a second acquisition of the same lock. Define ownership, nested-operation policy and invalid-token behavior before implementation.
- Independent statement handles alone do not provide transaction isolation on a shared connection. Prevent other tasks from entering the connection during an exclusive transaction.
- Coordinate close and shutdown with outstanding statements and reservations; no dangling connection references. Define and enforce lifetime ordering, reject unsafe close, and stop workers before application shutdown.
- Controlled finalization releases statements and reservations, and rolls back unfinished transactions. Cleanup must be exception-safe, idempotent and avoid masking the original exception; a failed rollback must not leave a connection silently reusable.
- SQLite native locking remains responsible for coordination between independent connections/processes. Native mutexes do not replace logical operation reservations.
- Backend operation synchronization does not make multi-operation Core business rules atomic; that is a separate concern.

## API direction

Illustrative usage, not final signatures:

```ada
DB.Open ("immobilien.db");

declare
   Transaction : Transaction_Type;
   Stmt        : SQLite.Statement_Type;
begin
   Transaction.Start (DB);
   Stmt.Prepare (Transaction,
     "INSERT INTO properties (name) VALUES (?)");
   Stmt.Bind_Text (1, "Example");
   Stmt.Execute;
   Stmt.Release;
   Transaction.Commit;
end;

DB.Close;
```

Use typed bind/read operations (integer, text, additional types only as needed). Preserve exact fixed-point storage, prepared parameters, schema validation and persistent ID allocation. Document index conventions and state transitions. Prefer explicit driver selection; no factory registry, universal variant holders or general reference counting until needed.

## Matreshka reference

Matreshka separates abstract database and query objects, uses shared base state, controlled wrappers, reference counting and a driver factory. Its design motivates our abstract base types and separate statement handles. We deliberately choose limited ownership and explicit driver selection for simplicity. Its public Close, Rollback and Transaction bodies in the inspected source contain null implementations; it is an architectural reference, not a verified concurrency or transaction implementation.

- [Abstract driver types](https://github.com/godunko/matreshka/blob/master/source/sql/matreshka-internals-sql_drivers.ads)
- [Driver lifetime management](https://github.com/godunko/matreshka/blob/master/source/sql/matreshka-internals-sql_drivers.adb)
- [Database API](https://github.com/godunko/matreshka/blob/master/source/sql/sql-databases.ads)
- [Query API](https://github.com/godunko/matreshka/blob/master/source/sql/sql-queries.ads)
- [SQLite driver](https://github.com/godunko/matreshka/tree/master/source/sql/sqlite3)

## Migration and verification

Develop directly on main. The existing backup branch backup/before-sql-driver-refactoring preserves the pre-refactoring code. Keep the existing backend API and domain layers unchanged.

1. Define common driver types, ownership and reservation contract.
2. Implement native SQLite connection and statement hooks.
3. Adapt generic SQL_Storage, SQL_Values, schema and record mappings.
4. Remove the existing package-wide backend guards only after equivalent operation-level protection is in place.
5. Test existing memory, SQLite and GUI behavior with assertions enabled and disabled.
6. Add tests for concurrent readers/writers, transaction isolation, exception rollback, statement finalization, close with active statements, failed native calls and independent connections.

This document records design decisions only; it does not claim the refactor or tests have been completed.
