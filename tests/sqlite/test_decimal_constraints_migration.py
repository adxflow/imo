"""Regression tests for the explicit v13 -> v14 decimal schema simplification."""

from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import tempfile

import test_field_names_migration as fields
import test_table_ids_migration as ids
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/014_decimal_constraints.py"))
migrate = MIGRATION["migrate"]


def fixture(path):
    ids.fixture(path)
    ids.migrate(path)


def rejects(db, sql):
    try:
        db.execute(sql)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError(f"Expected constraint failure: {sql}")


def success(path):
    before = legacy.snapshot(path)
    count, backup = migrate(path)
    assert count == 13 and backup == path.with_name(path.name + ".v13.bak")
    assert legacy.snapshot(backup) == before
    with closing(sqlite3.connect(backup)) as old, closing(sqlite3.connect(path)) as new, \
            closing(sqlite3.connect(":memory:")) as fresh:
        for sql in schema_commands():
            if not any(name in sql for name in ("bank_accounts", "bank_transactions")):
                fresh.execute(sql)
        assert new.execute("PRAGMA user_version").fetchone() == (14,)
        assert new.execute("PRAGMA application_id").fetchone() == (MIGRATION["APPLICATION_ID"],)
        assert fields.schema(new) == fields.schema(fresh)
        MIGRATION["check_integrity"](new)
        for table in ids.TABLES:
            for query in (f"PRAGMA table_info({table})",
                          f"PRAGMA foreign_key_list({table})",
                          f"SELECT * FROM {table} ORDER BY id"):
                assert new.execute(query).fetchall() == old.execute(query).fetchall(), (table, query)
        # Preserve high-water marks even if the latest row was deleted.
        assert new.execute("SELECT * FROM sqlite_sequence ORDER BY name").fetchall() == old.execute(
            "SELECT * FROM sqlite_sequence ORDER BY name").fetchall()
        new.execute("PRAGMA foreign_keys=ON")
        previous = new.execute("SELECT seq FROM sqlite_sequence WHERE name='deposits'").fetchone()[0]
        cursor = new.execute("INSERT INTO deposits(lease_id,date,amount,info) "
                             "SELECT lease_id,date,'-12.34',info FROM deposits LIMIT 1")
        assert cursor.lastrowid == previous + 1
        # The reform deliberately permits unvalidated raw SQL text. The Ada
        # integration tests verify that it rejects noncanonical reads.
        for table, columns in MIGRATION["COLUMNS"].items():
            for column in columns:
                new.execute(f"UPDATE {table} SET {column}='invalid'")
                assert new.execute(f"SELECT {column}, typeof({column}) FROM {table} LIMIT 1").fetchone() == (
                    "invalid", "text")
                rejects(new, f"UPDATE {table} SET {column}=NULL")
        rejects(new, "UPDATE deposits SET lease_id=99999999")
        rejects(new, "UPDATE deposits SET id=0")
        rejects(new, "UPDATE invoices SET allocatable=2")
        rejects(new, "INSERT INTO rents(lease_id,month,base_rent,service_charges,info) "
                     "SELECT lease_id,month,base_rent,service_charges,info FROM rents")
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
        # Back up committed WAL data, and retain a sequence above live IDs.
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE deposits SET amount='-9999999999999999.99'")
            wal.execute("INSERT INTO deposits(lease_id,date,amount,info) "
                        "SELECT lease_id,date,'0.01',info FROM deposits LIMIT 1")
            wal.execute("DELETE FROM deposits WHERE id=last_insert_rowid()")
            wal.commit()
            success(path)
        path = root / "empty.db"
        with closing(sqlite3.connect(path)) as db:
            db.executescript((ROOT / "migration/sqlite/013_schema.sql").read_text())
        migrate(path)
        with closing(sqlite3.connect(path)) as db:
            assert db.execute("SELECT * FROM sqlite_sequence").fetchall() == []
            assert db.execute("INSERT INTO properties(name) VALUES ('first')").lastrowid == 1

        # A late rebuild failure must roll back all earlier copies and counters.
        path = root / "rollback.db"
        failure(path, "CREATE TABLE imo_v14_billing (id INTEGER)", "already exists")
        assert legacy.snapshot(path.with_name(path.name + ".v13.bak")) == legacy.snapshot(path)
        failure(root / "custom_table.db", "ALTER TABLE billing ADD COLUMN custom TEXT", "unexpected version-13")
        failure(root / "version.db", "PRAGMA user_version=12", "expected an IMO")
        failure(root / "application.db", "PRAGMA application_id=1", "expected an IMO")

        path = root / "backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v13.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before

        path = root / "custom.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE VIEW amounts AS SELECT amount FROM deposits")
            db.execute("CREATE INDEX deposit_amount ON deposits(amount)")
            db.execute("CREATE TRIGGER amount_guard BEFORE UPDATE ON deposits "
                       "WHEN NEW.amount='' BEGIN SELECT RAISE(ABORT, 'guard'); END")
        migrate(path)
        with closing(sqlite3.connect(path)) as db:
            assert db.execute("SELECT * FROM amounts").fetchall() == db.execute("SELECT amount FROM deposits").fetchall()
            assert db.execute("PRAGMA index_info(deposit_amount)").fetchone()[2] == "amount"
            rejects(db, "UPDATE deposits SET amount=''")

    print("PASS: v13 -> v14 all 13 decimal CHECKs removed, exact data, IDs, sequences, "
          "remaining constraints, schema equivalence, WAL backup, custom dependencies and rollback")


if __name__ == "__main__":
    run()
