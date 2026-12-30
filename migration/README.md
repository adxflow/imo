# SQLite migrations

## Version 10 to 11: exact decimal text

Close all IMO processes. From the repository root:

```sh
python3 migration/sqlite/011_decimal_text.py demo.db
```

For a version-9 file, run the time migration below first. Version 11 is the
current runtime schema; neither migration runs automatically.

All thirteen decimal columns in nine tables change from scaled integers to
canonical TEXT in the original business units: area and monetary amounts
have exactly two fractional digits, readings exactly four. Examples:

| Old scaled integer | New storage | Domain |
| --- | --- | --- |
| 8550 | `85.50` | Area |
| -5025 | `-50.25` | Deposit movement |
| 123456 | `12.3456` | Meter reading |

The old suffixes `_centi` and `_units` are removed from column names:
`area`, `amount`, `reading_value`, `base_rent`, `service_charges`,
`deposit`, `costs` and `prepayments`. Values are converted using integer
division and remainder, with no floating point. The migration rejects values
outside the declared decimal precision, unexpected column layouts, custom
views/triggers or unexpected indexes on rebuilt tables instead of losing data.
It preserves IDs, foreign keys, standard indexes, timestamps and other data.
An online backup including committed WAL data is written to `demo.db.v10.bak`;
existing backups are never overwritten. The rebuild and version update are
one transaction, with integrity and foreign-key checks before commit.
Re-running on version 11 is a no-op. Keep the backup until verified.

For direct numeric SQL ordering use `CAST(replace(amount, '.', '') AS INTEGER)`
(scaled cents). Integer SUM is exact up to SQLite's signed 64-bit sum limit;
use appropriately sized exact Ada fixed-point accumulators for totals. Do not
sort decimal TEXT lexicographically or cast it to REAL.

Test: `python3 tests/sqlite/test_decimal_migration.py`.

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
Version 9 is not automatically opened or migrated; continue with the version-11 migration above.

Tests:

```sh
python3 tests/sqlite/test_time_migration.py
./tests/run-sqlite.sh
```

## Historical SQL

The SQL files 001 through 009 document the schema evolution up to version 9.
They are retained for reference and are not executed by the application or
the version-10 migration. Older schema versions are not supported.
