# Database migrations

SQLite migrations are kept in `sqlite/` and numbered by target schema version.

The current application uses schema version 1 (PRAGMA user_version), with
application_id 1229803313. The original schema is embedded in
src/backend/sql/sqlite/imo-backend-sql-sqlite_schema.adb.

For the Invoice implementation, add `sqlite/002_add_invoices.sql` together
with the matching embedded Ada migration and tests. Do not apply a version 2
migration until the application supports it.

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
