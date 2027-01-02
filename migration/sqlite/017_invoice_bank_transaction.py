#!/usr/bin/env python3
"""Explicit IMO SQLite v16 -> v17 migration: optional invoice source."""

import argparse
from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import sys

COMMON = runpy.run_path(str(Path(__file__).with_name("013_table_ids.py")))
APPLICATION_ID = COMMON["APPLICATION_ID"]
connect = COMMON["connect"]
check_integrity = COMMON["check_integrity"]
backup_database = COMMON["backup_database"]


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v16.bak")
    with closing(connect(path, "rw")) as db:
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (16, 17):
                raise ValueError("expected an IMO SQLite schema version 16 or 17")
            check_integrity(db)
            columns = {row[1] for row in db.execute("PRAGMA table_info(invoices)")}
            tables = {row[0] for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            if not {"invoices", "bank_accounts", "bank_transactions"} <= tables:
                raise ValueError("missing IMO banking tables")
            if version == 17:
                if "bank_transaction_id" not in columns:
                    raise ValueError("missing invoice bank reference")
                db.rollback()
                return None
            if "bank_transaction_id" in columns:
                raise ValueError("bank reference already exists in schema 16")
            backup_database(path, backup)
            # NULL represents No_Id in Ada and permits any number of manual
            # invoices. Non-NULL IDs are unique actual bank transactions.
            db.execute("ALTER TABLE invoices ADD COLUMN bank_transaction_id INTEGER "
                       "REFERENCES bank_transactions(id) ON DELETE RESTRICT")
            db.execute("CREATE UNIQUE INDEX invoices_bank_transaction ON invoices(bank_transaction_id)")
            check_integrity(db)
            db.execute("PRAGMA user_version=17")
            db.commit()
            return backup
        except BaseException:
            db.rollback()
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="existing IMO SQLite file (close IMO first)")
    args = parser.parse_args()
    try:
        backup = migrate(args.database)
    except (OSError, sqlite3.Error, ValueError) as exc:
        print(f"Migration failed; database unchanged: {exc}", file=sys.stderr)
        return 1
    print(f"Added invoice bank reference in schema 17. Backup: {backup}" if backup else
          "Already schema version 17; nothing changed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
