#!/usr/bin/env python3
"""Explicit, transactional IMO SQLite v11 -> v12 field-name migration."""

import argparse
from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import sys

COMMON = runpy.run_path(str(Path(__file__).with_name("010_natdb_time.py")))
APPLICATION_ID = COMMON["APPLICATION_ID"]
connect = COMMON["connect"]
check_integrity = COMMON["check_integrity"]
backup_database = COMMON["backup_database"]

# Fixed historical mapping, independent of future model/schema changes.
RENAMES = {
    "units": {"floor_number": "floor"},
    "metertypes": {"measurement_unit": "unit"},
    "building_meters": {"meter_number": "number"},
    "unit_meters": {"meter_number": "number"},
    "building_meter_readings": {"reading_date": "date", "reading_value": "value"},
    "unit_meter_readings": {"reading_date": "date", "reading_value": "value"},
    "invoices": {"invoice_number": "number", "invoice_date": "date"},
    "rents": {"rent_month": "month"},
    "payments": {"entry_date": "date", "payment_reference": "reference"},
    "deposits": {"entry_date": "date"},
}


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v11.bak")
    with closing(connect(path, "rw")) as db:
        db.execute("PRAGMA foreign_keys=ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (11, 12):
                raise ValueError("expected an IMO SQLite schema version 11 or 12")
            if version == 12:
                db.rollback()
                return 0, None

            if sqlite3.sqlite_version_info < (3, 25, 0):
                raise ValueError("SQLite 3.25 or newer is required for RENAME COLUMN")

            check_integrity(db)
            if db.execute("SELECT last_id FROM imo_identity WHERE singleton=1").fetchone() is None:
                raise ValueError("missing IMO identity sequence")
            backup_database(path, backup)
            count = 0
            # RENAME COLUMN changes metadata only and updates dependent CHECK,
            # UNIQUE, index, trigger and view definitions. If SQLite cannot
            # resolve a dependency unambiguously, it fails and we roll back.
            for table, columns in RENAMES.items():
                for previous, current in columns.items():
                    db.execute(f'ALTER TABLE "{table}" RENAME COLUMN "{previous}" TO "{current}"')
                    count += 1
            check_integrity(db)
            db.execute("PRAGMA user_version=12")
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
        print("Already schema version 12; nothing changed.")
    else:
        print(f"Renamed {count} columns in schema 12. Backup: {backup}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
