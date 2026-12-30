# SQLite migrations

## Version 9 to 10: NATDB time format

Close all IMO processes. Run with Python 3.8 or newer from the repository root:

```sh
python3 migration/sqlite/010_natdb_time.py demo.db
```

The input must be an existing IMO SQLite database with schema version 9.
The script converts all fifteen time columns in ten tables, including the
`No_Time` sentinel, without converting time fractions to floating point.
For example:

```text
2026-02-01 12:34:56|0.987654321|0
2026-02-01 12:34:56.987654321
```

The script uses the GNAT nanosecond representation of NATDB's SQLite backend.
It refuses malformed times, leap seconds, or precision beyond nanoseconds
rather than losing data. IDs, amounts, foreign keys and table definitions are
unchanged. An SQLite online backup (including any committed WAL data) is
written to `demo.db.v9.bak` before updates. Existing backups are never
overwritten. The updates and schema version change are atomic. Re-running on
version 10 does nothing. If a valid backup already exists after a failed
migration, keep it under a different name before retrying.

Keep the backup until you've verified the migrated database with the new
IMO build. To revert, close IMO, restore the backup to a separate file and
use a version-9 executable; do not overwrite a live SQLite database.
Version 9 is not automatically opened or migrated by the version-10 runtime.

Tests:

```sh
python3 tests/sqlite/test_time_migration.py
./tests/run-sqlite.sh
```

## Historical SQL

The SQL files 001 through 009 document the schema evolution up to version 9.
They are retained for reference and are not executed by the application or
the version-10 migration. Older schema versions are not supported.
