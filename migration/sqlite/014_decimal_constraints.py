#!/usr/bin/env python3
"""Explicit IMO SQLite v13 -> v14 migration: keep decimal validation in Ada."""

import argparse
from contextlib import closing
from pathlib import Path
import re
import runpy
import sqlite3
import sys

COMMON = runpy.run_path(str(Path(__file__).with_name("013_table_ids.py")))
APPLICATION_ID = COMMON["APPLICATION_ID"]
connect = COMMON["connect"]
check_integrity = COMMON["check_integrity"]
backup_database = COMMON["backup_database"]
ident = COMMON["ident"]

# Only the thirteen domain-decimal constraints are removed.
COLUMNS = {
    "units": ("area",),
    "building_meter_readings": ("value",),
    "unit_meter_readings": ("value",),
    "invoices": ("amount",),
    "leases": ("base_rent", "service_charges", "deposit"),
    "rents": ("base_rent", "service_charges"),
    "payments": ("amount",),
    "deposits": ("amount",),
    "billing": ("costs", "prepayments"),
}


def definitions():
    # Historical DDL is independent of the current application source.
    source = Path(__file__).with_name("013_schema.sql").read_text(encoding="utf-8")
    return {match.group(1): line.rstrip(";")
            for line in source.splitlines()
            if (match := re.match(r"CREATE TABLE (\w+)\s*\(", line))}


def normalized(sql):
    # ALTER TABLE may quote identifiers. Ignore formatting outside literals,
    # but never ignore changes to a string literal or to schema tokens.
    tokens = re.findall(r"'(?:''|[^'])*'|\"(?:\"\"|[^\"])*\"|[A-Za-z_][A-Za-z_0-9]*|\d+|[^\s]", sql)
    return tuple(token[1:-1] if token.startswith('"') else token for token in tokens)


def simplify(sql, columns):
    # The input is the frozen, trusted schema (not arbitrarily supplied SQL).
    # All CHECK expressions are inline after TEXT NOT NULL.
    for column in columns:
        match = re.search(r"\b" + re.escape(column) + r" TEXT NOT NULL (CHECK\()", sql)
        if not match:
            raise ValueError(f"{column}: missing expected decimal CHECK")
        start = match.start(1)
        depth = 1
        # Skip quoted literals when locating the matching closing parenthesis.
        for token in re.finditer(r"'(?:''|[^'])*'|[()]", sql[match.end():]):
            if token.group() == "(":
                depth += 1
            elif token.group() == ")":
                depth -= 1
                if depth == 0:
                    sql = sql[:start - 1] + sql[match.end() + token.end():]
                    break
        else:
            raise ValueError(f"{column}: unbalanced CHECK")
    return sql


def rebuild(db, table, old_ddl, columns):
    actual = db.execute("SELECT sql FROM sqlite_master WHERE type='table' AND name=?",
                        (table,)).fetchone()
    if actual is None or normalized(actual[0]) != normalized(old_ddl):
        raise ValueError(f"{table}: unexpected version-13 table definition; manual migration required")

    indexes = db.execute("SELECT sql FROM sqlite_master WHERE type='index' "
                         "AND tbl_name=? AND sql IS NOT NULL", (table,)).fetchall()
    sequence = db.execute("SELECT seq FROM sqlite_sequence WHERE name=?", (table,)).fetchall()
    maximum = db.execute(f"SELECT coalesce(max(id), 0) FROM {ident(table)}").fetchone()[0]
    if (len(sequence) > 1 or
            (sequence and (type(sequence[0][0]) is not int or sequence[0][0] < maximum)) or
            (not sequence and maximum != 0)):
        raise ValueError(f"{table}: invalid SQLite identity sequence")

    temp = "imo_v14_" + table
    ddl = simplify(old_ddl, columns)
    db.execute(ddl.replace("CREATE TABLE " + table, "CREATE TABLE " + ident(temp), 1))
    names = ", ".join(ident(row[1]) for row in db.execute(f"PRAGMA table_info({ident(table)})"))
    db.execute(f"INSERT INTO {ident(temp)} ({names}) SELECT {names} FROM {ident(table)}")
    if db.execute(f"SELECT count(*) FROM {ident(temp)}").fetchone() != db.execute(
            f"SELECT count(*) FROM {ident(table)}").fetchone():
        raise ValueError(f"{table}: row count mismatch")

    db.execute(f"DROP TABLE {ident(table)}")
    db.execute(f"ALTER TABLE {ident(temp)} RENAME TO {ident(table)}")
    for (sql,) in indexes:
        db.execute(sql)

    # Restore the exact previous counter, including IDs of deleted rows.
    # An empty never-used table can have no sqlite_sequence row at all.
    db.execute("DELETE FROM sqlite_sequence WHERE name=?", (table,))
    if sequence:
        db.execute("INSERT INTO sqlite_sequence (name, seq) VALUES (?, ?)",
                   (table, sequence[0][0]))


def migrate(filename):
    path = Path(filename).resolve(strict=True)
    backup = path.with_name(path.name + ".v13.bak")
    with closing(connect(path, "rw")) as db:
        db.execute("PRAGMA foreign_keys=OFF")
        db.execute("PRAGMA legacy_alter_table=ON")
        db.execute("BEGIN IMMEDIATE")
        try:
            application_id = db.execute("PRAGMA application_id").fetchone()[0]
            version = db.execute("PRAGMA user_version").fetchone()[0]
            if application_id != APPLICATION_ID or version not in (13, 14):
                raise ValueError("expected an IMO SQLite schema version 13 or 14")
            if version == 14:
                db.rollback()
                return 0, None

            check_integrity(db)
            old_schema = definitions()
            dependencies = db.execute("SELECT type, name, sql FROM sqlite_master "
                                      "WHERE type IN ('view','trigger') ORDER BY rowid").fetchall()
            backup_database(path, backup)
            # Do not fire triggers when copying data; restore custom objects
            # after rebuilding the tables under their original names.
            for kind in ("trigger", "view"):
                for object_type, name, _ in dependencies:
                    if object_type == kind:
                        db.execute(f"DROP {kind.upper()} {ident(name)}")
            for table, columns in COLUMNS.items():
                rebuild(db, table, old_schema[table], columns)
            for kind in ("view", "trigger"):
                for object_type, _, sql in dependencies:
                    if object_type == kind:
                        db.execute(sql)
            check_integrity(db)
            db.execute("PRAGMA user_version=14")
            db.commit()
            return sum(map(len, COLUMNS.values())), backup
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
        print("Already schema version 14; nothing changed.")
    else:
        print(f"Simplified {count} decimal constraints in schema 14. Backup: {backup}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
