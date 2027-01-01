#!/usr/bin/env python3
"""Explicit IMO SQLite v14 -> v15 migration: bank accounts and booked transactions."""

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
TABLES = COMMON["TABLES"]

DDL = (
    "CREATE TABLE bank_accounts ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), name TEXT NOT NULL, "
    "bank_name TEXT NOT NULL, account_holder TEXT NOT NULL, iban TEXT NOT NULL UNIQUE, bic TEXT NOT NULL, "
    "currency TEXT NOT NULL, info TEXT NOT NULL)",
    "CREATE TABLE bank_transactions ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), "
    "bank_account_id INTEGER NOT NULL REFERENCES bank_accounts(id) ON DELETE RESTRICT, "
    "booking_date TEXT NOT NULL, value_date TEXT NOT NULL, booking_text TEXT NOT NULL, purpose TEXT NOT NULL, "
    "creditor_id TEXT NOT NULL, mandate_reference TEXT NOT NULL, end_to_end_reference TEXT NOT NULL, "
    "counterparty_name TEXT NOT NULL, counterparty_iban TEXT NOT NULL, counterparty_bic TEXT NOT NULL, "
    "amount TEXT NOT NULL, currency TEXT NOT NULL, booked INTEGER NOT NULL "
    "CHECK(typeof(booked) = 'integer' AND booked IN (0, 1)))",
    "CREATE INDEX bank_transactions_account ON bank_transactions(bank_account_id)",
)


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v14.bak")
    with closing(connect(path, "rw")) as db:
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (14, 15):
                raise ValueError("expected an IMO SQLite schema version 14 or 15")
            check_integrity(db)
            names = {row[0] for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            if not set(TABLES) <= names:
                raise ValueError("missing existing IMO tables")
            if version == 15:
                if not {"bank_accounts", "bank_transactions"} <= names:
                    raise ValueError("missing banking tables in schema 15")
                db.rollback()
                return None
            if {"bank_accounts", "bank_transactions"} & names:
                raise ValueError("banking tables already exist in schema 14")
            backup_database(path, backup)
            for sql in DDL:
                db.execute(sql)
            check_integrity(db)
            db.execute("PRAGMA user_version=15")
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
    print(f"Added bank tables in schema 15. Backup: {backup}" if backup else
          "Already schema version 15; nothing changed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
