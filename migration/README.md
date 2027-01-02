# SQLite migrations

## Version 16 to 17: invoice source

Close all IMO processes. Run from the repository root:

```sh
python3 migration/sqlite/017_invoice_bank_transaction.py demo.db
```

Adds a nullable unique foreign key from invoices to bank_transactions. Existing
invoices are unchanged and have a NULL source, mapped to No_Id in Ada.
The migration backs up committed data to demo.db.v16.bak, is atomic, refuses
to overwrite backups, and is a no-op on version 17. Test: `python3 tests/sqlite/test_invoice_bank_migration.py`.

## Version 15 to 16: payment source

Close all IMO processes. Run from the repository root:

```sh
python3 migration/sqlite/016_payment_bank_transaction.py demo.db
```

Adds a nullable unique foreign key from payments to bank_transactions. Existing
payments are unchanged and have a NULL source, mapped to No_Id in Ada.
The migration backs up committed data to demo.db.v15.bak, is atomic, refuses
to overwrite backups, and is a no-op on version 16. Test: `python3 tests/sqlite/test_payment_bank_migration.py`.

## Version 14 to 15: banking

Close all IMO processes. Run from the repository root:

```sh
python3 migration/sqlite/015_bank.py demo.db
```

Adds `bank_accounts` and `bank_transactions` (native table-local IDs,
unique account IBAN, restricted foreign key, exact text amounts).
The migration leaves existing tables, values, identities and sequences
unchanged. It creates a consistent `demo.db.v14.bak` including committed WAL
data, refuses to overwrite a backup, and rolls back on failure. Re-running on
version 15 is a no-op. Test: `python3 tests/sqlite/test_bank_migration.py`.

## Version 13 to 14: simplified decimal definitions

Close all IMO processes. Run from the repository root:

```sh
python3 migration/sqlite/014_decimal_constraints.py demo.db
```

Version 14 removes thirteen decimal CHECK expressions in nine tables. Area,
amount and reading columns remain TEXT NOT NULL. All values, IDs, table-local
AUTOINCREMENT sequences, foreign keys, other constraints, indexes, views
and triggers remain intact. IMO.Database.Values writes canonical decimal text
and rejects noncanonical stored values on read; Core validates business rules.
When inserting directly through SQL, use quoted strings with exactly two
fractional digits for area and amounts and four for readings. SQLite no longer
checks the decimal format or sign; direct SQL bypasses business validation.

The migration backs up committed data (including WAL) to demo.db.v13.bak,
never overwrites a backup, and rebuilds the affected tables atomically.
Unexpected table definitions are rejected rather than overwritten. Integrity
and foreign-key checks run before and after the migration. Re-running on
version 14 is a no-op. Keep the backup until verified.

Test: `python3 tests/sqlite/test_decimal_constraints_migration.py`.

## Version 12 to 13: database-generated table IDs

Close all IMO processes. Run from the repository root:

```sh
python3 migration/sqlite/013_table_ids.py demo.db
```

Version 13 uses SQLite INTEGER PRIMARY KEY AUTOINCREMENT on all fifteen
business tables. Existing IDs, foreign keys, values, constraints, indexes,
views and triggers are preserved; the global imo_identity table is removed.
Each sqlite_sequence counter starts at the greater of the old global
high-water mark and the largest existing ID in that table. Thereafter IDs
are independent per table. Direct SQL inserts can omit id; they bypass Core
business validation. Explicit IDs can override automatic allocation.

The migration backs up committed data (including WAL) to demo.db.v12.bak
and refuses to overwrite a backup. The rebuild and version update are atomic,
with integrity and foreign-key verification before and after the changes.
Unsupported schema dependencies are rejected rather than discarded. Re-running
on version 13 is a no-op. Keep the backup until the new build and data are verified.
Continue with the version-14 migration above.

Test: `python3 tests/sqlite/test_table_ids_migration.py`.

## Version 11 to 12: consistent field names

Close all IMO processes. Run with Python 3.8+ and SQLite 3.25+:

```sh
python3 migration/sqlite/012_field_names.py demo.db
```

Version 12 introduced consistent field names. All 91 business column names now
match the lowercased names in schema.xml, which remains a domain-only schema.
Fourteen columns in ten tables are renamed:

| Table(s) | Old name | New name |
| --- | --- | --- |
| units | floor_number | floor |
| metertypes | measurement_unit | unit |
| building_meters, unit_meters | meter_number | number |
| building_meter_readings, unit_meter_readings | reading_date | date |
| building_meter_readings, unit_meter_readings | reading_value | value |
| invoices | invoice_number | number |
| invoices | invoice_date | date |
| rents | rent_month | month |
| payments, deposits | entry_date | date |
| payments | payment_reference | reference |

SQLite's transactional RENAME COLUMN preserves all data and updates dependent
CHECK/UNIQUE expressions, indexes and other valid schema dependencies.
An online backup, including committed WAL data, is saved as
`demo.db.v11.bak` and never overwritten. Integrity and foreign-key checks
run before and after the renames. Any failure rolls back every rename and the
version update. Re-running on version 12 is a no-op.

For version 9 or 10, complete the preceding migrations below first. After version 12, run the version-13 migration above.
Keep the backups until the new executable and data have been verified.
No migration runs automatically at startup.

Test: `python3 tests/sqlite/test_field_names_migration.py`.


## Version 10 to 11: exact decimal text

Close all IMO processes. From the repository root:

```sh
python3 migration/sqlite/011_decimal_text.py demo.db
```

For a version-9 file, run the time migration below first. After version 11, continue with the version-12 migration above. No migration runs automatically.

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
Version 9 is not automatically opened or migrated; continue with the version-11 and version-12 migrations above.

Tests:

```sh
python3 tests/sqlite/test_time_migration.py
./tests/run-sqlite.sh
```

## Historical SQL

The SQL files 001 through 009 document the schema evolution up to version 9.
They are retained for reference and are not executed by the application or
the version-10 migration. Older schema versions are not supported.
