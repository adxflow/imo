#!/usr/bin/env python3
"""Explicit, transactional IMO SQLite v12 -> v13 table-local automatic IDs."""

import argparse
from contextlib import closing
from pathlib import Path
import re
import runpy
import sqlite3
import sys

COMMON = runpy.run_path(str(Path(__file__).with_name("010_natdb_time.py")))
APPLICATION_ID = COMMON["APPLICATION_ID"]
connect = COMMON["connect"]
check_integrity = COMMON["check_integrity"]
backup_database = COMMON["backup_database"]

TABLES = (
    "properties", "buildings", "units", "metertypes",
    "building_meters", "unit_meters", "building_meter_readings",
    "unit_meter_readings", "invoices", "tenants", "leases", "rents",
    "payments", "deposits", "billing",
)


def ident(name):
    return '"' + name.replace('"', '""') + '"'


def rebuild(db, table, old_high_water):
    ddl = db.execute("SELECT sql FROM sqlite_master WHERE type='table' AND name=?",
                     (table,)).fetchone()
    if ddl is None:
        raise ValueError(f"{table}: missing version-12 table")
    columns = db.execute(f"PRAGMA table_xinfo({ident(table)})").fetchall()
    if not columns or columns[0][1:3] != ("id", "INTEGER") or not columns[0][5]:
        raise ValueError(f"{table}: missing integer primary key")
    if any(row[6] for row in columns):
        raise ValueError(f"{table}: unsupported hidden/generated columns")

    # Preserve the actual schema, including any additional table constraints.
    temp = "imo_v13_" + table
    sql, renamed = re.subn(r'^CREATE TABLE\s+(?:"' + re.escape(table) + r'"|' +
                           re.escape(table) + r')\s*\(',
                           f"CREATE TABLE {ident(temp)} (", ddl[0], count=1, flags=re.I)
    sql, changed = re.subn(r'\bid\s+INTEGER\s+PRIMARY\s+KEY\s+CHECK\s*\(\s*id\s*>\s*0\s*\)',
                           "id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0)",
                           sql, count=1, flags=re.I)
    if renamed != 1 or changed != 1:
        raise ValueError(f"{table}: unexpected version-12 identity definition")

    indexes = db.execute("SELECT sql FROM sqlite_master WHERE type='index' "
                         "AND tbl_name=? AND sql IS NOT NULL", (table,)).fetchall()
    names = ", ".join(ident(row[1]) for row in columns)
    db.execute(sql)
    db.execute(f"INSERT INTO {ident(temp)} ({names}) SELECT {names} FROM {ident(table)}")
    if db.execute(f"SELECT count(*) FROM {ident(temp)}").fetchone() != db.execute(
        f"SELECT count(*) FROM {ident(table)}").fetchone():
        raise ValueError(f"{table}: row count mismatch")

    db.execute(f"DROP TABLE {ident(table)}")
    db.execute(f"ALTER TABLE {ident(temp)} RENAME TO {ident(table)}")
    for (sql,) in indexes:
        db.execute(sql)

    # The old global high-water mark was the only historical record of
    # deleted IDs. Conservatively start each independent sequence at least
    # there (or at its actual maximum ID if a raw insert exceeded it).
    maximum = db.execute(f"SELECT coalesce(max(id), 0) FROM {ident(table)}").fetchone()[0]
    high_water = max(old_high_water, maximum)
    result = db.execute("UPDATE sqlite_sequence SET seq=? WHERE name=?", (high_water, table))
    if result.rowcount == 0:
        db.execute("INSERT INTO sqlite_sequence (name, seq) VALUES (?, ?)", (table, high_water))
    elif result.rowcount != 1:
        raise ValueError(f"{table}: unexpected SQLite sequence rows")


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v12.bak")
    with closing(connect(path, "rw")) as db:
        # SQLite's safe table rebuild procedure: foreign-key actions are
        # disabled only for this connection, then every FK is checked.
        db.execute("PRAGMA foreign_keys=OFF")
        db.execute("PRAGMA legacy_alter_table=ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (12, 13):
                raise ValueError("expected an IMO SQLite schema version 12 or 13")
            if version == 13:
                db.rollback()
                return 0, None

            check_integrity(db)
            sequence = db.execute("SELECT last_id FROM imo_identity WHERE singleton=1").fetchone()
            if sequence is None or type(sequence[0]) is not int or sequence[0] < 0:
                raise ValueError("invalid legacy IMO identity sequence")
            # Refuse schema dependencies on the obsolete technical table.
            for (table,) in db.execute("SELECT name FROM sqlite_master WHERE type='table'"):
                if any(row[2].lower() == "imo_identity" for row in
                       db.execute(f"PRAGMA foreign_key_list({ident(table)})")):
                    raise ValueError(f"{table}: foreign key depends on imo_identity")
            dependencies = db.execute("SELECT type, name, sql FROM sqlite_master "
                                      "WHERE type IN ('view','trigger') ORDER BY rowid").fetchall()
            for kind, name, sql in dependencies:
                if sql is None or re.search(r'\bimo_identity\b', sql, flags=re.I):
                    raise ValueError(f"{kind} {name}: depends on removed imo_identity")

            backup_database(path, backup)
            # Do not fire application triggers while copying existing rows.
            # Temporarily remove views and triggers, restoring their original
            # definitions after all table names have been restored.
            for kind in ("trigger", "view"):
                for object_type, name, _ in dependencies:
                    if object_type == kind:
                        db.execute(f"DROP {kind.upper()} {ident(name)}")
            for table in TABLES:
                rebuild(db, table, sequence[0])
            db.execute("DROP TABLE imo_identity")
            for kind in ("view", "trigger"):
                for object_type, _, sql in dependencies:
                    if object_type == kind:
                        db.execute(sql)
            check_integrity(db)
            db.execute("PRAGMA user_version=13")
            db.commit()
            return len(TABLES), backup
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
        print("Already schema version 13; nothing changed.")
    else:
        print(f"Enabled automatic IDs on {count} tables in schema 13. Backup: {backup}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
