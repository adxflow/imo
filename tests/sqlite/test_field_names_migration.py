"""Regression tests for the explicit v11 -> v12 column renames."""

from contextlib import closing
from pathlib import Path
import re
import runpy
import sqlite3
import tempfile

import test_decimal_migration as decimal
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/012_field_names.py"))
migrate = MIGRATION["migrate"]
RENAMES = MIGRATION["RENAMES"]


def fixture(path):
    decimal.fixture(path)
    decimal.migrate(path)


def schema(db):
    # SQLite quotes identifiers on ALTER TABLE, but the schema semantics
    # (including CHECK and UNIQUE expressions) must match a fresh database.
    return {name: re.sub(r'\s+|"', '', sql)
            for name, sql in db.execute("SELECT name, sql FROM sqlite_master WHERE sql IS NOT NULL")}


def success(path):
    before = legacy.snapshot(path)
    count, backup = migrate(path)
    assert count == 14 and backup == path.with_name(path.name + ".v11.bak")
    assert legacy.snapshot(backup) == before
    with closing(sqlite3.connect(backup)) as old, closing(sqlite3.connect(path)) as new, \
            closing(sqlite3.connect(":memory:")) as fresh:
        assert new.execute("PRAGMA user_version").fetchone() == (12,)
        assert new.execute("PRAGMA application_id").fetchone() == (MIGRATION["APPLICATION_ID"],)
        MIGRATION["check_integrity"](new)
        for sql in schema_commands():
            fresh.execute(sql)
        assert schema(new) == schema(fresh)
        for (table,) in old.execute("SELECT name FROM sqlite_master WHERE type='table'"):
            old_columns = old.execute(f"PRAGMA table_info({table})").fetchall()
            new_columns = new.execute(f"PRAGMA table_info({table})").fetchall()
            expected = [(cid, RENAMES.get(table, {}).get(name, name), *rest)
                        for cid, name, *rest in old_columns]
            assert new_columns == expected, table
            assert new.execute(f"SELECT * FROM {table} ORDER BY 1").fetchall() == old.execute(
                f"SELECT * FROM {table} ORDER BY 1").fetchall(), table
            assert new.execute(f"PRAGMA foreign_key_list({table})").fetchall() == old.execute(
                f"PRAGMA foreign_key_list({table})").fetchall(), table
        assert new.execute("SELECT value FROM building_meter_readings").fetchone() == ("99999999999999.9999",)
        assert new.execute("SELECT value FROM unit_meter_readings").fetchone() == ("0.0001",)
        assert new.execute("SELECT amount FROM deposits").fetchone() == ("-9999999999999999.99",)
        decimal.reject(new, "building_meter_readings", "value", ["1.00", "-1.0000", "1.00001"])
        try:
            new.execute("INSERT INTO building_meter_readings SELECT 99, building_meter_id, date, value "
                        "FROM building_meter_readings")
        except sqlite3.IntegrityError:
            pass
        else:
            raise AssertionError("renamed unique constraint lost")
        new.rollback()
    after = legacy.snapshot(path)
    assert migrate(path) == (0, None) and legacy.snapshot(path) == after


def failure(path, sql, message):
    fixture(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute(sql)
    before = legacy.snapshot(path)
    try:
        migrate(path)
    except (ValueError, sqlite3.Error) as exc:
        assert message in str(exc), exc
    else:
        raise AssertionError("invalid legacy database accepted")
    assert legacy.snapshot(path) == before


def run():
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "complete.db"
        fixture(path)
        # Committed WAL data is included in the backup and remains unchanged.
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE properties SET name='WAL content'")
            wal.commit()
            success(path)
        # A late conflict proves earlier ALTER TABLE operations roll back.
        path = root / "rollback.db"
        failure(path, "ALTER TABLE deposits RENAME COLUMN entry_date TO date", "entry_date")
        assert legacy.snapshot(path.with_name(path.name + ".v11.bak")) == legacy.snapshot(path)
        failure(root / "version.db", "PRAGMA user_version=10", "expected an IMO")
        failure(root / "application.db", "PRAGMA application_id=1", "expected an IMO")
        path = root / "backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v11.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before

        # SQLite rewrites existing references to renamed columns in custom
        # views, indexes and triggers without altering their stored data.
        path = root / "dependencies.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE VIEW invoice_dates AS SELECT invoice_date FROM invoices")
            db.execute("CREATE INDEX payment_ref ON payments(payment_reference)")
            db.execute("CREATE TRIGGER invoice_guard BEFORE UPDATE OF invoice_date ON invoices "
                       "WHEN NEW.invoice_date='' BEGIN SELECT RAISE(ABORT, 'guard'); END")
        migrate(path)
        with closing(sqlite3.connect(path)) as db:
            assert db.execute("SELECT date FROM invoice_dates").fetchone() == db.execute(
                "SELECT date FROM invoices").fetchone()
            assert db.execute("PRAGMA index_info(payment_ref)").fetchone()[2] == "reference"
            try:
                db.execute("UPDATE invoices SET date=''")
            except sqlite3.IntegrityError as exc:
                assert "guard" in str(exc)
            else:
                raise AssertionError("renamed trigger lost")
    print("PASS: v11 -> v12 all 14 renames, fresh schema equivalence, all rows/IDs unchanged, "
          "constraints, dependencies, WAL backup, version checks, idempotence and rollback")


if __name__ == "__main__":
    run()
