# Database migrations

SQLite migrations are kept in `sqlite/` and numbered by target schema version.

The current application uses schema version 2 (PRAGMA user_version), with
application_id 1229803313. The schema and migration are embedded in
`src/backend/sql/sqlite/imo-backend-sql-sqlite_schema.adb`.

| Version | SQL | Purpose |
| --- | --- | --- |
| 1 | `sqlite/001_initial.sql` | Original schema; reproducible test fixture |
| 2 | `sqlite/002_add_invoices.sql` | Add invoices and their building index |

Close all running IMO instances and back up your existing database before
opening it with the updated application. On Initialize, IMO automatically
migrates a valid version-1 file to version 2; new files reach the same schema.
The migration adds only the invoice table and index, checks foreign key
integrity, and updates the version atomically. Existing rows and the common
identity sequence are not rewritten. Version-1 executables reject version-2
files; retain the backup for rollback to the old executable.

Do not run the SQL fragments manually against a live IMO database. The Ada
initializer owns the transaction, application/version checks and version bump;
the files here document and reproduce the DDL. SQL-only verification:
`python3 tests/sqlite/test_migration.py`. The native Ada integration tests
(`./tests/run-sqlite.sh`) also open a version-1 fixture, migrate it and test
reopen and failure recovery in both assertion modes.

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
