# Database migrations

SQLite migrations are kept in `sqlite/` and numbered by target schema version.

The current application uses schema version 9 (PRAGMA user_version), with
application_id 1229803313. The schema and migrations are embedded in
`src/backend/sql/sqlite/imo-backend-sql-sqlite_schema.adb`.

| Version | SQL | Purpose |
| --- | --- | --- |
| 1 | `sqlite/001_initial.sql` | Original schema; reproducible test fixture |
| 2 | `sqlite/002_add_invoices.sql` | Incoming invoices |
| 3 | `sqlite/003_add_tenants.sql` | Independent tenants |
| 4 | `sqlite/004_add_leases.sql` | Lease between a unit and a tenant |
| 5 | `sqlite/005_add_rents.sql` | Monthly rent receivables |
| 6 | `sqlite/006_add_payments.sql` | Rent payments |
| 7 | `sqlite/007_add_deposits.sql` | Deposit movements |
| 8 | `sqlite/008_add_billing.sql` | Manually recorded billing results |
| 9 | `sqlite/009_add_invoice_allocatable.sql` | Invoice allocation flag (existing and new records default to false) |

Close all running IMO instances and back up your existing database before
opening it with the updated application. On Initialize, IMO automatically
applies every missing migration from the current version to version 9, inside
one transaction. New files reach the same schema; existing tables, records
and the common identity sequence are not rewritten. Version advances only
after successful integrity checks. An older executable cannot open the newer
format; retain the backup for rollback to the old executable.

Do not run the SQL fragments manually against a live IMO database. The Ada
initializer owns the transaction, application/version checks and version bump;
the files here document and reproduce the DDL. SQL-only verification:

```sh
python3 tests/sqlite/test_migration.py
python3 tests/sqlite/test_rental_migration.py
```

The native Ada integration suite (`./tests/run-sqlite.sh`) also exercises
version-1, version-2 and version-8 populated databases, migration rollback, new rental
CRUD, exact amounts and reopen in both assertion modes.

Migration rules:

- Verify the application ID and source schema version before changing data.
- Enable foreign keys and run each migration in a write transaction.
- Preserve existing records and the shared identity sequence.
- Check foreign key integrity before committing.
- Advance user_version only after successful migration.
- Roll back on failure; reject unsupported versions.
- Back up existing databases before upgrading.
- Keep the executable independent of external SQL files.
- Test both fresh initialization and upgrading an existing database.
