"""Regression tests for exact v10 -> v11 decimal text persistence."""
from contextlib import closing
from decimal import Decimal
from pathlib import Path
import re
import runpy
import sqlite3
import tempfile

import test_time_migration as legacy

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/011_decimal_text.py"))
migrate, convert = MIGRATION["migrate"], MIGRATION["convert"]


def fixture(path):
    legacy.create_fixture(path)
    legacy.MIGRATION.migrate(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute("UPDATE units SET area_centi=999999999999")
        db.execute("UPDATE invoices SET amount_centi=999999999999999999")
        db.execute("UPDATE building_meter_readings SET reading_value_units=999999999999999999")
        db.execute("UPDATE unit_meter_readings SET reading_value_units=1")
        db.execute("UPDATE deposits SET amount_centi=-999999999999999999")


def reject(db, table, column, values):
    for value in values:
        try:
            db.execute(f"UPDATE {table} SET {column}=?", (value,))
        except sqlite3.IntegrityError:
            pass
        else:
            raise AssertionError((table, column, value))


def success(path):
    before = legacy.snapshot(path)
    count, backup = migrate(path)
    assert count == 13 and backup == path.with_name(path.name + ".v10.bak")
    assert legacy.snapshot(backup) == before
    mapping = MIGRATION["COLUMNS"]
    with closing(sqlite3.connect(backup)) as old, closing(sqlite3.connect(path)) as new:
        assert new.execute("PRAGMA user_version").fetchone() == (11,)
        assert new.execute("PRAGMA application_id").fetchone() == (MIGRATION["APPLICATION_ID"],)
        MIGRATION["check_integrity"](new)
        for (table,) in old.execute("SELECT name FROM sqlite_master WHERE type='table'"):
            old_columns = old.execute(f"PRAGMA table_info({table})").fetchall()
            new_columns = new.execute(f"PRAGMA table_info({table})").fetchall()
            replacements = mapping.get(table, {})
            for a, b in zip(old_columns, new_columns):
                if a[1] in replacements:
                    assert (b[1], b[2]) == (replacements[a[1]][0], "TEXT")
                else:
                    assert a == b
            expected = []
            for row in old.execute(f"SELECT * FROM {table} ORDER BY id" if table != "imo_identity"
                                   else "SELECT * FROM imo_identity"):
                result = []
                for column, value in zip(old_columns, row):
                    if column[1] in replacements:
                        _, scale, digits = replacements[column[1]]
                        # Independent exact check, no binary floating point.
                        result.append(format(Decimal(value).scaleb(-scale), f".{scale}f"))
                    else:
                        result.append(value)
                expected.append(tuple(result))
            assert new.execute(f"SELECT * FROM {table} ORDER BY 1").fetchall() == expected
        assert old.execute("SELECT name FROM sqlite_master WHERE type='index' ORDER BY name").fetchall() == new.execute(
            "SELECT name FROM sqlite_master WHERE type='index' ORDER BY name").fetchall()
        assert new.execute("SELECT area FROM units").fetchone() == ("9999999999.99",)
        assert new.execute("SELECT amount FROM invoices").fetchone() == ("9999999999999999.99",)
        assert new.execute("SELECT reading_value FROM building_meter_readings").fetchone() == ("99999999999999.9999",)
        assert new.execute("SELECT reading_value FROM unit_meter_readings").fetchone() == ("0.0001",)
        assert new.execute("SELECT amount FROM deposits").fetchone() == ("-9999999999999999.99",)
        assert new.execute("SELECT deposit FROM leases").fetchone() == ("0.00",)
        bad = [" 1.00", "+1.00", "01.00", "1,00", "1.0", "1.000", "1..0", "1e2",
               "1.00\0", "١.٠٠", "10000000000000000.00", b"1.00", None]
        reject(new, "invoices", "amount", bad + ["0.00", "-1.00"])
        reject(new, "units", "area", bad + ["10000000000.00", "0.00", "-1.00"])
        reject(new, "deposits", "amount", bad + ["-0.00", "0.00", "-01.00", "-1.0"])
        reject(new, "building_meter_readings", "reading_value",
               ["1.00", "1.00000", "-1.0000", "1.0.00", "100000000000000.0000"])
        new.rollback()
        # Text lexical order is wrong for 2 vs 10 and signed amounts.
        # If SQL numeric ordering is needed, remove the dot, cast to INTEGER.
        new.execute("CREATE TEMP TABLE decimals (value TEXT NOT NULL)")
        values = ["-10.00", "-2.00", "2.00", "10.00", "9999999999999999.99", "0.01"]
        new.executemany("INSERT INTO decimals VALUES (?)", ((v,) for v in values))
        ordered = [v for v, in new.execute("SELECT value FROM decimals ORDER BY CAST(replace(value,'.','') AS INTEGER)")]
        assert ordered == sorted(values, key=Decimal)
        total, kind = new.execute("SELECT sum(CAST(replace(value,'.','') AS INTEGER)), "
                                  "typeof(sum(CAST(replace(value,'.','') AS INTEGER))) FROM decimals").fetchone()
        assert kind == "integer" and Decimal(total).scaleb(-2) == sum(map(Decimal, values))
    after = legacy.snapshot(path)
    assert migrate(path) == (0, None) and legacy.snapshot(path) == after


def failure(path, sql, message):
    fixture(path)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute(sql)
    before = legacy.snapshot(path)
    try:
        migrate(path)
    except (ValueError, sqlite3.Error) as exc:
        assert message in str(exc), exc
    else:
        raise AssertionError("invalid legacy database accepted")
    assert legacy.snapshot(path) == before


def run():
    runtime = (ROOT / "src/database/sqlite/imo-database.adb").read_text()
    runtime = runtime.split("procedure Create_Schema", 1)[1].split("end Create_Schema;", 1)[0]
    commands = ["".join(re.findall(r'"([^"]*)"', expr))
                for expr in re.findall(r'DB\.Execute\s*\((.*?)\);', runtime, re.S)]
    assert all(ddl in commands for ddl in MIGRATION["definitions"]().values())
    assert convert(-1, 2, 18) == "-0.01"
    assert convert(0, 4, 18) == "0.0000"
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "complete.db"
        fixture(path)
        # Committed WAL content must be included in the migration and backup.
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE properties SET name='WAL content'")
            wal.commit()
            success(path)
        path = root / "range.db"
        failure(path, "UPDATE billing SET costs_centi=1000000000000000000", "precision")
        assert legacy.snapshot(path.with_name(path.name + ".v10.bak")) == legacy.snapshot(path)
        failure(root / "custom.db", "CREATE INDEX custom ON invoices(amount_centi)", "indexes")
        failure(root / "version.db", "PRAGMA user_version=9", "expected an IMO")
        failure(root / "app.db", "PRAGMA application_id=1", "expected an IMO")
        path = root / "backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v10.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before
    print("PASS: v10 -> v11 all 13 decimal columns, boundary values, signs, zero, "
          "constraints, exact numeric ordering/sum, WAL backup, idempotence and rollback")


if __name__ == "__main__":
    run()
