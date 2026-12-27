"""SQL-only regression for the embedded SQLite migration (no Ada compiler needed)."""
from pathlib import Path
import re
import sqlite3

ROOT = Path(__file__).resolve().parents[2]
SCHEMA = (ROOT / "src/backend/sql/sqlite/imo-backend-sql-sqlite_schema.adb").read_text()
V1 = (ROOT / "migration/sqlite/001_initial.sql").read_text()
V2 = (ROOT / "migration/sqlite/002_add_invoices.sql").read_text()
DATA = (ROOT / "tests/sqlite/fixtures/v1_data.sql").read_text()


def embedded(name):
    body = SCHEMA.split(f"{name} : constant String :=", 1)[1]
    body = body.split('";', 1)[0] + '";'
    return "".join(re.findall(r'"([^"]*)"', body))


def compact(sql):
    return "".join(sql.split())


assert compact(embedded("Schema_SQL")) == compact(V1.split("PRAGMA application_id")[0])
assert compact(embedded("Invoice_SQL")) == compact(V2)


def fixture():
    db = sqlite3.connect(":memory:")
    db.executescript(V1)
    db.executescript(DATA)
    return db


def migrate(db):
    assert db.execute("PRAGMA application_id").fetchone() == (1229803313,)
    assert db.execute("PRAGMA user_version").fetchone() == (1,)
    db.execute("BEGIN IMMEDIATE")
    try:
        # execute each statement separately so Python does not implicitly commit.
        for statement in V2.split(";"):
            if statement.strip():
                db.execute(statement)
        if db.execute("PRAGMA foreign_key_check").fetchone():
            raise sqlite3.IntegrityError("Foreign key check failed")
        db.execute("PRAGMA user_version = 2")
        db.commit()
    except Exception:
        db.rollback()
        raise


def snapshot(db):
    tables = [t[0] for t in db.execute(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name"
    )]
    return {t: db.execute(f'SELECT * FROM "{t}" ORDER BY 1').fetchall() for t in tables}


with fixture() as db:
    old = snapshot(db)
    migrate(db)
    assert db.execute("PRAGMA user_version").fetchone() == (2,)
    assert snapshot(db) == dict(old, invoices=[])
    db.execute("INSERT INTO invoices VALUES (43,2,'RE-1','2026','', 'Supplier',999999999999999999,'')")
    assert db.execute("SELECT amount_centi, typeof(amount_centi) FROM invoices").fetchone() == (999999999999999999, "integer")
    for sql in (
        "INSERT INTO invoices VALUES (44,999,'R','2026','','S',1,'')",
        "INSERT INTO invoices VALUES (44,2,'R','2026','','S',0,'')",
        "INSERT INTO invoices VALUES (44,2,'R','2026','','S',1.5,'')",
        "DELETE FROM buildings WHERE id=2",
    ):
        try:
            db.execute(sql)
        except sqlite3.IntegrityError:
            pass
        else:
            raise AssertionError(f"Invalid operation accepted: {sql}")

# A failed integrity check after DDL must roll back the added table and version.
with fixture() as db:
    db.execute("PRAGMA foreign_keys = OFF")
    db.execute("UPDATE units SET building_id=999")
    db.commit()
    db.execute("PRAGMA foreign_keys = ON")
    old = snapshot(db)
    try:
        migrate(db)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError("Corrupt version 1 migrated")
    assert snapshot(db) == old
    assert db.execute("PRAGMA user_version").fetchone() == (1,)

print("PASS: SQLite v1 -> v2 SQL preservation, exact cents, constraints and rollback")
