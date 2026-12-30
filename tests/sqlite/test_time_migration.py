"""Regression tests for the explicit v9 -> v10 migration (synthetic data only)."""
import importlib.util
from pathlib import Path
import re
import sqlite3
import sys
import tempfile
from contextlib import closing

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location(
    "time_migration", ROOT / "migration" / "sqlite" / "010_natdb_time.py"
)
MIGRATION = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MIGRATION)

INSTALLED = "2026-01-01 00:00:00|0.123456789|0"
READING = "2026-02-01 12:34:56|0.987654321|0"
NO_TIME = "1901-01-01 00:00:00|0.0|0"
MIDNIGHT = "2026-01-01 00:00:00|0.0|0"


def create_fixture(path):
    source = (ROOT / "src/database/sqlite/imo-database.adb").read_text()
    create = source.split("procedure Create_Schema", 1)[1].split("end Create_Schema;", 1)[0]
    commands = [
        "".join(re.findall(r'"([^"]*)"', expr))
        for expr in re.findall(r'DB\.Execute\s*\((.*?)\);', create, re.S)
    ]
    assert not path.exists()
    with closing(sqlite3.connect(path)) as db, db:
        db.execute("PRAGMA foreign_keys=ON")
        for sql in commands:
            db.execute(sql)
        db.execute("PRAGMA user_version=9")
        db.execute("UPDATE imo_identity SET last_id=15")
        rows = {
            "properties": (1, "Property"),
            "buildings": (2, 1, "Building", "Street", "01234", "City"),
            "units": (3, 2, "Unit", 8550, 0, "Info"),
            "metertypes": (4, "Water", "m3"),
            "building_meters": (5, 2, 4, "B-1", INSTALLED, READING, ""),
            "building_meter_readings": (6, 5, READING, 10000),
            "unit_meters": (7, 3, 4, "U-1", INSTALLED, NO_TIME, ""),
            "unit_meter_readings": (8, 7, READING, 20000),
            "invoices": (9, 2, "RE-1", INSTALLED, READING, "Supplier", 1234, "", 1),
            "tenants": (10, "", "First", "Last", "", "", "", "", "", ""),
            "leases": (11, 3, 10, MIDNIGHT, NO_TIME, 10000, 2000, 0, ""),
            "rents": (12, 11, MIDNIGHT, 10000, 2000, ""),
            "payments": (13, 11, READING, 12000, "Payment", ""),
            "deposits": (14, 11, READING, 500, ""),
            "billing": (15, 11, MIDNIGHT, READING, 100, 200, ""),
        }
        for table, row in rows.items():
            db.execute(f"INSERT INTO {table} VALUES ({', '.join('?' for _ in row)})", row)


def snapshot(path):
    with closing(sqlite3.connect(path)) as db:
        return db.execute("PRAGMA user_version").fetchone()[0], list(db.iterdump())


def verify_success(path):
    before = snapshot(path)
    count, backup = MIGRATION.migrate(path)
    assert count == 15
    assert backup == path.with_name(path.name + ".v9.bak")
    assert snapshot(backup) == before
    with closing(sqlite3.connect(backup)) as old, closing(sqlite3.connect(path)) as new:
        assert new.execute("PRAGMA user_version").fetchone() == (10,)
        assert new.execute("PRAGMA application_id").fetchone() == (MIGRATION.APPLICATION_ID,)
        MIGRATION.check_integrity(new)
        for (table,) in old.execute("SELECT name FROM sqlite_master WHERE type='table'"):
            old_rows = old.execute(f"SELECT * FROM {table} ORDER BY 1").fetchall()
            new_rows = new.execute(f"SELECT * FROM {table} ORDER BY 1").fetchall()
            columns = [row[1] for row in old.execute(f"PRAGMA table_info({table})")]
            expected = [
                tuple(MIGRATION.convert(value) if column in MIGRATION.TIME_COLUMNS.get(table, ())
                      else value for column, value in zip(columns, row))
                for row in old_rows
            ]
            assert new_rows == expected, table
        assert new.execute("SELECT invoice_date, due_date FROM invoices").fetchone() == (
            "2026-01-01 00:00:00.123456789", "2026-02-01 12:34:56.987654321"
        )
        assert new.execute("SELECT removed_at FROM unit_meters").fetchone() == (
            "1901-01-01 00:00:00.000000000",
        )
    after = snapshot(path)
    assert MIGRATION.migrate(path) == (0, None)
    assert snapshot(path) == after and snapshot(backup) == before


def expect_failure(path, sql, expected_message):
    create_fixture(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute(sql)
    before = snapshot(path)
    try:
        MIGRATION.migrate(path)
    except (ValueError, sqlite3.Error) as exc:
        assert expected_message in str(exc), exc
    else:
        raise AssertionError("migration unexpectedly succeeded")
    assert snapshot(path) == before


def run():
    assert MIGRATION.convert(MIDNIGHT) == "2026-01-01 00:00:00.000000000"
    assert MIGRATION.convert("2026-01-01 00:00:00|0.12|0") == "2026-01-01 00:00:00.120000000"
    assert MIGRATION.convert("2026-01-01 00:00:00|0.123456789000|0") == "2026-01-01 00:00:00.123456789"
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "complete.db"
        create_fixture(path)
        # Keep a WAL connection open so the backup must include WAL commits.
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE properties SET name='WAL content'")
            wal.commit()
            verify_success(path)
        expect_failure(root / "bad.db", "UPDATE billing SET end_date='invalid'", "invalid legacy timestamp")
        expect_failure(root / "leap.db",
                       "UPDATE billing SET end_date='2016-12-31 23:59:59|0.0|1'", "leap second")
        expect_failure(root / "precision.db",
                       "UPDATE billing SET end_date='2026-01-01 00:00:00|0.1234567891|0'", "precision")
        expect_failure(root / "foreign.db", "PRAGMA application_id=123", "expected an IMO")
        expect_failure(root / "version.db", "PRAGMA user_version=8", "expected an IMO")
        # These two distinct legacy strings normalize to the same timestamp.
        # Earlier table updates must roll back when the unique constraint fails.
        path = root / "collision.db"
        expect_failure(path, "INSERT INTO building_meter_readings VALUES (16,5,"
                       "'2026-02-01 12:34:56|0.9876543210|0',10000)", "UNIQUE")
        assert snapshot(path.with_name(path.name + ".v9.bak")) == snapshot(path)
        path = root / "existing-backup.db"
        create_fixture(path)
        backup = path.with_name(path.name + ".v9.bak")
        backup.write_bytes(b"do not replace")
        before = snapshot(path)
        try:
            MIGRATION.migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"do not replace" and snapshot(path) == before
        path = root / "missing.db"
        try:
            MIGRATION.migrate(path)
        except FileNotFoundError:
            pass
        else:
            raise AssertionError("missing database accepted")
        assert not path.exists()
    print("PASS: v9 -> v10 all 15 time columns, exact nanoseconds, No_Time, WAL backup, "
          "idempotence, validation, version checks, backup protection and rollback")


if __name__ == "__main__":
    if len(sys.argv) == 2:
        path = Path(sys.argv[1])
        create_fixture(path)
        verify_success(path)
    else:
        run()
