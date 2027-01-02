"""Verify the explicit v15 -> v16 payment source migration."""

from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import tempfile

import test_bank_migration as previous
import test_field_names_migration as fields
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/016_payment_bank_transaction.py"))
migrate = MIGRATION["migrate"]


def fixture(path):
    previous.fixture(path)
    previous.migrate(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("INSERT INTO bank_accounts(name,bank_name,account_holder,iban,bic,currency,info) "
                   "VALUES('test','','','DE89370400440532013000','','EUR','')")
        db.execute("INSERT INTO bank_transactions(bank_account_id,booking_date,value_date,booking_text,purpose,"
                   "creditor_id,mandate_reference,end_to_end_reference,counterparty_name,counterparty_iban,"
                   "counterparty_bic,amount,currency,booked) VALUES(1,?,?, '', '', '', '', '', '', '', '', '50.00','EUR',1)",
                   ("2026-02-01 00:00:00.000000000",) * 2)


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
        path = root / "payments.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE payments SET info='legacy manual payment'")
            wal.commit()
            before = legacy.snapshot(path)
            backup = migrate(path)
            assert backup == path.with_name(path.name + ".v15.bak")
            assert legacy.snapshot(backup) == before
            with closing(sqlite3.connect(path)) as new, closing(sqlite3.connect(backup)) as old, \
                    closing(sqlite3.connect(":memory:")) as fresh:
                for sql in schema_commands(16):
                    fresh.execute(sql)
                assert fields.schema(new) == fields.schema(fresh)
                assert new.execute("PRAGMA user_version").fetchone() == (16,)
                old_payments = old.execute("SELECT * FROM payments ORDER BY id").fetchall()
                assert new.execute("SELECT * FROM payments ORDER BY id").fetchall() == [
                    row + (None,) for row in old_payments]
                for table in set(previous.MIGRATION["TABLES"]) | {"bank_accounts", "bank_transactions"}:
                    if table != "payments":
                        assert new.execute(f"SELECT * FROM {table} ORDER BY id").fetchall() == old.execute(
                            f"SELECT * FROM {table} ORDER BY id").fetchall()
                assert new.execute("SELECT * FROM sqlite_sequence ORDER BY name").fetchall() == old.execute(
                    "SELECT * FROM sqlite_sequence ORDER BY name").fetchall()
                new.execute("PRAGMA foreign_keys=ON")
                # Multiple NULL manual payments and one non-NULL source are allowed.
                insert = ("INSERT INTO payments(lease_id,date,amount,reference,info,bank_transaction_id) "
                          "SELECT lease_id,date,amount,reference,info,{} FROM payments LIMIT 1")
                new.execute(insert.format("NULL"))
                linked = new.execute(insert.format("1")).lastrowid
                rejected(new, insert.format("1"))
                rejected(new, insert.format("99999"))
                rejected(new, "DELETE FROM bank_transactions WHERE id=1")
                new.execute("DELETE FROM payments WHERE id=?", (linked,))
                assert new.execute("SELECT count(*) FROM bank_transactions").fetchone() == (1,)
                new.execute(insert.format("1"))
                new.rollback()
                MIGRATION["check_integrity"](new)
            after = legacy.snapshot(path)
            assert migrate(path) is None and legacy.snapshot(path) == after

        path = root / "conflicting-index.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE INDEX payments_bank_transaction ON properties(name)")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except sqlite3.Error:
            pass
        else:
            raise AssertionError("index conflict accepted")
        assert legacy.snapshot(path) == before
        with closing(sqlite3.connect(path)) as db:
            assert "bank_transaction_id" not in {row[1] for row in db.execute("PRAGMA table_info(payments)")}

        path = root / "existing-backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v15.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before
    print("PASS: v15 -> v16 payment source, nullable unique FK, existing data/IDs, schema equivalence, backup and rollback")


if __name__ == "__main__":
    run()
