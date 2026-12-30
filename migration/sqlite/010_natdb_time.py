#!/usr/bin/env python3
"""Explicit, transactional IMO SQLite v9 -> v10 timestamp migration."""

import argparse
import datetime
import os
from pathlib import Path
import re
import sqlite3
import sys
from contextlib import closing

APPLICATION_ID = 0x494D4F31
TIME_COLUMNS = {
    "building_meters": ("installed_at", "removed_at"),
    "unit_meters": ("installed_at", "removed_at"),
    "building_meter_readings": ("reading_date",),
    "unit_meter_readings": ("reading_date",),
    "invoices": ("invoice_date", "due_date"),
    "leases": ("start_date", "end_date"),
    "rents": ("rent_month",),
    "payments": ("entry_date",),
    "deposits": ("entry_date",),
    "billing": ("start_date", "end_date"),
}
LEGACY_TIME = re.compile(
    r"([0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2})"
    r"\|0\.([0-9]+)\|([01])"
)


def convert(value):
    """Match NATDB SQLite's GNAT nanosecond text format, without float rounding."""
    match = LEGACY_TIME.fullmatch(value) if isinstance(value, str) else None
    if not match:
        raise ValueError("invalid legacy timestamp")
    base, fraction, leap = match.groups()
    if leap == "1":
        raise ValueError("NATDB SQLite cannot represent a leap second")
    date = datetime.datetime.strptime(base, "%Y-%m-%d %H:%M:%S")
    if not 1901 <= date.year <= 2399:
        raise ValueError("timestamp outside Ada.Calendar range")
    if len(fraction.rstrip("0")) > 9:
        raise ValueError("timestamp precision exceeds GNAT nanoseconds")
    return base + "." + fraction[:9].ljust(9, "0")


def connect(path, mode):
    return sqlite3.connect(path.as_uri() + "?mode=" + mode, uri=True, timeout=5)


def check_integrity(db):
    if db.execute("PRAGMA integrity_check").fetchall() != [("ok",)]:
        raise ValueError("SQLite integrity check failed")
    if db.execute("PRAGMA foreign_key_check").fetchone() is not None:
        raise ValueError("SQLite foreign key check failed")


def backup_database(path, backup):
    # Reserve the destination atomically; never overwrite a previous backup.
    fd = os.open(backup, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    os.close(fd)
    try:
        # Our writer lock prevents changes, while a second connection can
        # read the pre-migration snapshot, including committed WAL content.
        with closing(connect(path, "ro")) as source, closing(connect(backup, "rw")) as target:
            source.backup(target)
            check_integrity(target)
    except BaseException:
        backup.unlink(missing_ok=True)
        raise


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v9.bak")
    with closing(connect(path, "rw")) as db:
        db.execute("PRAGMA foreign_keys = ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (9, 10):
                raise ValueError("expected an IMO SQLite schema version 9 or 10")
            if version == 10:
                db.rollback()
                return 0, None

            check_integrity(db)
            if db.execute("SELECT last_id FROM imo_identity WHERE singleton = 1").fetchone() is None:
                raise ValueError("missing IMO identity sequence")
            # Validate every table and all values before any database changes.
            updates = []
            for table, columns in TIME_COLUMNS.items():
                for row in db.execute(f"SELECT id, {', '.join(columns)} FROM {table}"):
                    values = []
                    for column, value in zip(columns, row[1:]):
                        try:
                            values.append(convert(value))
                        except ValueError as exc:
                            raise ValueError(f"{table}.{column}, id={row[0]}: {exc}") from exc
                    updates.append((table, columns, row[0], values))

            backup_database(path, backup)
            count = 0
            for table, columns, identity, values in updates:
                assignments = ", ".join(column + " = ?" for column in columns)
                result = db.execute(
                    f"UPDATE {table} SET {assignments} WHERE id = ?", (*values, identity)
                )
                if result.rowcount != 1:
                    raise ValueError(f"unexpected update count in {table}, id={identity}")
                count += len(values)
            check_integrity(db)
            db.execute("PRAGMA user_version = 10")
            db.commit()
            return count, backup
        except BaseException:
            db.rollback()
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="existing IMO SQLite file (close IMO first)")
    args = parser.parse_args()
    try:
        count, backup = migrate(args.database)
    except (OSError, sqlite3.Error, ValueError) as exc:
        print(f"Migration failed; database unchanged: {exc}", file=sys.stderr)
        return 1
    if backup is None:
        print("Already schema version 10; nothing changed.")
    else:
        print(f"Migrated {count} timestamp values to schema 10. Backup: {backup}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
