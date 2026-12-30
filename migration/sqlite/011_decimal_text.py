#!/usr/bin/env python3
"""Explicit, transactional IMO SQLite v10 -> v11 decimal text migration."""

import argparse
from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import sys

# Reuse the exact same lock-compatible backup and integrity checks as v9 -> v10.
COMMON = runpy.run_path(str(Path(__file__).with_name("010_natdb_time.py")))
APPLICATION_ID = COMMON["APPLICATION_ID"]
connect = COMMON["connect"]
check_integrity = COMMON["check_integrity"]
backup_database = COMMON["backup_database"]

# Old column -> (new column, scale, total digits).
AREA = ("area", 2, 12)
READING = ("reading_value", 4, 18)
AMOUNT = ("amount", 2, 18)
RENT = {"base_rent_centi": ("base_rent", 2, 18),
        "service_charges_centi": ("service_charges", 2, 18)}
COLUMNS = {
    "units": {"area_centi": AREA},
    "building_meter_readings": {"reading_value_units": READING},
    "unit_meter_readings": {"reading_value_units": READING},
    "invoices": {"amount_centi": AMOUNT},
    "leases": {**RENT, "deposit_centi": ("deposit", 2, 18)},
    "rents": RENT,
    "payments": {"amount_centi": AMOUNT},
    "deposits": {"amount_centi": AMOUNT},
    "billing": {"costs_centi": ("costs", 2, 18),
                "prepayments_centi": ("prepayments", 2, 18)},
}
INDEXES = {
    "units": {"units_building"},
    "invoices": {"invoices_building"},
    "leases": {"leases_unit", "leases_tenant"},
    "rents": {"rents_lease"},
    "payments": {"payments_lease"},
    "deposits": {"deposits_lease"},
    "billing": {"billing_lease"},
}


def convert(value, scale, digits):
    if type(value) is not int or abs(value) >= 10 ** digits:
        raise ValueError("scaled integer outside declared decimal precision")
    whole, fraction = divmod(abs(value), 10 ** scale)
    return ("-" if value < 0 else "") + f"{whole}.{fraction:0{scale}d}"


def definitions():
    """Frozen version-11 DDL; never depend on the current runtime schema."""
    source = Path(__file__).with_suffix(".sql").read_text(encoding="utf-8")
    commands = "\n".join(line for line in source.splitlines()
                         if not line.startswith("--")).split(";")
    return {sql.split()[2]: sql.strip() for sql in commands if sql.strip()}


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v10.bak")
    with closing(connect(path, "rw")) as db:
        # SQLite's documented table rebuild pattern: disable FK actions before
        # BEGIN, rebuild under a writer lock, then check every FK before commit.
        db.execute("PRAGMA foreign_keys=OFF")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (10, 11):
                raise ValueError("expected an IMO SQLite schema version 10 or 11")
            if version == 11:
                db.rollback()
                return 0, None

            check_integrity(db)
            if db.execute("SELECT last_id FROM imo_identity WHERE singleton=1").fetchone() is None:
                raise ValueError("missing IMO identity sequence")
            # Refuse nonstandard dependencies rather than silently destroying
            # custom schema objects or leaving references to old column names.
            if db.execute("SELECT name FROM sqlite_master WHERE type IN ('view','trigger')").fetchone():
                raise ValueError("custom views/triggers require manual migration")
            ddl = definitions()
            if ddl.keys() != COLUMNS.keys():
                raise ValueError("invalid version-11 replacement schema")
            backup_database(path, backup)
            count = 0
            for table, mapping in COLUMNS.items():
                indexes = db.execute(
                    "SELECT name, sql FROM sqlite_master WHERE type='index' "
                    "AND tbl_name=? AND sql IS NOT NULL", (table,)
                ).fetchall()
                if {name for name, _ in indexes} != INDEXES.get(table, set()):
                    raise ValueError(f"{table}: unexpected indexes; manual migration required")
                old_columns = db.execute(f"PRAGMA table_xinfo({table})").fetchall()
                old_names = [row[1] for row in old_columns]
                if not mapping.keys() <= set(old_names) or any(row[6] for row in old_columns):
                    raise ValueError(f"{table}: unexpected legacy columns")
                new_names = [mapping[name][0] if name in mapping else name for name in old_names]
                temp = "imo_v11_" + table
                db.execute(ddl[table].replace("CREATE TABLE " + table, "CREATE TABLE " + temp, 1))
                new_columns = db.execute(f"PRAGMA table_info({temp})").fetchall()
                if [row[1] for row in new_columns] != new_names:
                    raise ValueError(f"{table}: unexpected legacy column order or names")
                for old, new in zip(old_columns, new_columns):
                    expected_type = "INTEGER" if old[1] in mapping else new[2]
                    if old[2].upper() != expected_type.upper():
                        raise ValueError(f"{table}.{old[1]}: unexpected legacy type")
                insert = f"INSERT INTO {temp} VALUES ({', '.join('?' for _ in new_names)})"
                for row in db.execute(f"SELECT * FROM {table}"):
                    values = []
                    for column, value in zip(old_names, row):
                        if column in mapping:
                            _, scale, digits = mapping[column]
                            try:
                                value = convert(value, scale, digits)
                            except ValueError as exc:
                                raise ValueError(f"{table}.{column}, id={row[0]}: {exc}") from exc
                            count += 1
                        values.append(value)
                    db.execute(insert, values)
                if db.execute(f"SELECT count(*) FROM {temp}").fetchone() != db.execute(
                    f"SELECT count(*) FROM {table}"
                ).fetchone():
                    raise ValueError(f"{table}: row count mismatch")
                db.execute(f"DROP TABLE {table}")
                db.execute(f"ALTER TABLE {temp} RENAME TO {table}")
                for _, sql in indexes:
                    db.execute(sql)
            check_integrity(db)
            db.execute("PRAGMA user_version=11")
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
        print("Already schema version 11; nothing changed.")
    else:
        print(f"Migrated {count} decimal values to schema 11. Backup: {backup}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
