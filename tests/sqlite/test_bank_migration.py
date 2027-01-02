"""Verify the explicit v14 -> v15 banking migration with existing data."""

from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import tempfile

import test_decimal_constraints_migration as previous
import test_field_names_migration as fields
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/015_bank.py"))
migrate = MIGRATION["migrate"]


def fixture(path):
    previous.fixture(path)
    previous.migrate(path)


def run():
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "bank.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE deposits SET amount='-12.34'")
            wal.commit()
            before = legacy.snapshot(path)
            backup = migrate(path)
            assert backup == path.with_name(path.name + ".v14.bak")
            assert legacy.snapshot(backup) == before
            with closing(sqlite3.connect(path)) as new, closing(sqlite3.connect(backup)) as old, \
                    closing(sqlite3.connect(":memory:")) as fresh:
                for sql in schema_commands(15):
                    fresh.execute(sql)
                assert fields.schema(new) == fields.schema(fresh)
                assert new.execute("PRAGMA user_version").fetchone() == (15,)
                for table in MIGRATION["TABLES"]:
                    assert new.execute(f"SELECT * FROM {table} ORDER BY id").fetchall() == old.execute(
                        f"SELECT * FROM {table} ORDER BY id").fetchall(), table
                assert new.execute("SELECT * FROM sqlite_sequence ORDER BY name").fetchall() == old.execute(
                    "SELECT * FROM sqlite_sequence ORDER BY name").fetchall()
                assert new.execute("SELECT count(*) FROM bank_accounts").fetchone() == (0,)
                assert new.execute("SELECT count(*) FROM bank_transactions").fetchone() == (0,)
                MIGRATION["check_integrity"](new)
            after = legacy.snapshot(path)
            assert migrate(path) is None and legacy.snapshot(path) == after

        # A conflicting name fails after the backup, not after a partial commit.
        path = root / "rollback.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE INDEX bank_transactions_account ON properties(name)")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except sqlite3.Error:
            pass
        else:
            raise AssertionError("conflicting index accepted")
        assert legacy.snapshot(path) == before
        with closing(sqlite3.connect(path)) as db:
            assert db.execute("PRAGMA user_version").fetchone() == (14,)
            assert not db.execute("SELECT name FROM sqlite_master WHERE name='bank_accounts'").fetchall()

        path = root / "existing-backup.db"
        fixture(path)
        path.with_name(path.name + ".v14.bak").write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert legacy.snapshot(path) == before
    print("PASS: v14 -> v15 banking migration, old data/IDs, fresh schema equivalence, WAL backup, idempotency and rollback")


if __name__ == "__main__":
    run()
