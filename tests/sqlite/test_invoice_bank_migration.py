"""Verify the explicit v16 -> v17 invoice source migration."""

from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import tempfile

import test_payment_bank_migration as previous
import test_field_names_migration as fields
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/017_invoice_bank_transaction.py"))
migrate = MIGRATION["migrate"]


def fixture(path):
    previous.fixture(path)
    previous.migrate(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute("UPDATE bank_transactions SET amount='-50.00'")


def rejected(db, sql):
    try:
        db.execute(sql)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError(f"constraint accepted: {sql}")


def run():
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "invoices.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE invoices SET info='legacy manual invoice'")
            wal.commit()
            before = legacy.snapshot(path)
            backup = migrate(path)
            assert backup == path.with_name(path.name + ".v16.bak")
            assert legacy.snapshot(backup) == before
            with closing(sqlite3.connect(path)) as new, closing(sqlite3.connect(backup)) as old, \
                    closing(sqlite3.connect(":memory:")) as fresh:
                for sql in schema_commands(17):
                    fresh.execute(sql)
                assert fields.schema(new) == fields.schema(fresh)
                assert new.execute("PRAGMA user_version").fetchone() == (17,)
                old_invoices = old.execute("SELECT * FROM invoices ORDER BY id").fetchall()
                assert new.execute("SELECT * FROM invoices ORDER BY id").fetchall() == [
                    row + (None,) for row in old_invoices]
                for table in set(previous.previous.MIGRATION["TABLES"]) | {"bank_accounts", "bank_transactions"}:
                    if table != "invoices":
                        assert new.execute(f"SELECT * FROM {table} ORDER BY id").fetchall() == old.execute(
                            f"SELECT * FROM {table} ORDER BY id").fetchall()
                assert new.execute("SELECT * FROM sqlite_sequence ORDER BY name").fetchall() == old.execute(
                    "SELECT * FROM sqlite_sequence ORDER BY name").fetchall()
                new.execute("PRAGMA foreign_keys=ON")
                # Multiple NULL manual invoices and one non-NULL source are allowed.
                insert = ("INSERT INTO invoices(building_id,number,date,due_date,supplier,amount,info,allocatable,bank_transaction_id) "
                          "SELECT building_id,number,date,due_date,supplier,amount,info,allocatable,{} FROM invoices LIMIT 1")
                new.execute(insert.format("NULL"))
                linked = new.execute(insert.format("1")).lastrowid
                rejected(new, insert.format("1"))
                rejected(new, insert.format("99999"))
                rejected(new, "DELETE FROM bank_transactions WHERE id=1")
                new.execute("DELETE FROM invoices WHERE id=?", (linked,))
                assert new.execute("SELECT count(*) FROM bank_transactions").fetchone() == (1,)
                new.execute(insert.format("1"))
                new.rollback()
                MIGRATION["check_integrity"](new)
            after = legacy.snapshot(path)
            assert migrate(path) is None and legacy.snapshot(path) == after

        path = root / "conflicting-index.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE INDEX invoices_bank_transaction ON properties(name)")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except sqlite3.Error:
            pass
        else:
            raise AssertionError("index conflict accepted")
        assert legacy.snapshot(path) == before
        with closing(sqlite3.connect(path)) as db:
            assert "bank_transaction_id" not in {row[1] for row in db.execute("PRAGMA table_info(invoices)")}

        path = root / "existing-backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v16.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before
    print("PASS: v16 -> v17 invoice source, nullable unique FK, existing data/IDs, schema equivalence, backup and rollback")


if __name__ == "__main__":
    run()
