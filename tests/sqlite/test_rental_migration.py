"""SQL-only validation of version 1..9, including existing version-2 invoices."""
from pathlib import Path
import re
import sqlite3
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
SCHEMA = (ROOT / "src/backend/sql/sqlite/imo-backend-sql-sqlite_schema.adb").read_text()
FILES = sorted((ROOT / "migration/sqlite").glob("*.sql"))
NAMES = ["Schema", "Invoice", "Tenant", "Lease", "Rent", "Payment", "Deposit", "Billing", "Invoice_Allocatable"]
SQL = [p.read_text() for p in FILES]
DATA = (ROOT / "tests/sqlite/fixtures/v1_data.sql").read_text()
assert len(SQL) == len(NAMES) == 9

# The XML model and hand-written Ada record must agree on the Boolean field.
invoice = ET.parse(ROOT / "schema.xml").find("./record[@name='Invoice']")
assert invoice is not None
assert invoice.find("./field[@name='Allocatable']").get("type") == "Boolean"
model = (ROOT / "src/model/imo-model-invoices.ads").read_text()
assert re.search(r"\bAllocatable\s*:\s*Boolean\s*:=\s*False\s*;", model)


def compact(s):
    return "".join(s.split())


def embedded(name):
    body = SCHEMA.split(f"{name}_SQL : constant String :=", 1)[1]
    return "".join(re.findall(r'"([^"]*)"', body.split('";', 1)[0] + '";'))


for number, (name, sql) in enumerate(zip(NAMES, SQL), 1):
    assert compact(embedded(name)) == compact(sql.split("PRAGMA application_id")[0]), number


def tables(db):
    return [t[0] for t in db.execute(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name"
    )]


def snapshot(db):
    return {t: db.execute(f'SELECT * FROM "{t}" ORDER BY 1').fetchall() for t in tables(db)}


# SQL-only simulation of the actual Ada initialize transaction.
def migrate(db):
    version = db.execute("PRAGMA user_version").fetchone()[0]
    assert db.execute("PRAGMA application_id").fetchone() == (1229803313,)
    assert 1 <= version <= len(SQL)
    db.execute("BEGIN IMMEDIATE")
    try:
        for script in SQL[version:]:
            for statement in script.split(";"):
                if statement.strip():
                    db.execute(statement)
        if db.execute("PRAGMA foreign_key_check").fetchone():
            raise sqlite3.IntegrityError("Broken foreign key")
        db.execute(f"PRAGMA user_version = {len(SQL)}")
        db.commit()
    except Exception:
        db.rollback()
        raise


# One record per new table as soon as its version exists.
INSERTS = [
    "INSERT INTO invoices VALUES (43,2,'RE-1','2026-01-01','','Supplier',12345,'Invoice info')",
    "INSERT INTO tenants VALUES (44,'Herr','Max','Muster','example@example.invalid','','','','','Tenant info')",
    "INSERT INTO leases VALUES (45,3,44,'2026-01-01','',85000,20000,255000,'Lease info')",
    "INSERT INTO rents VALUES (46,45,'2026-01-01',85000,20000,'Rent info')",
    "INSERT INTO payments VALUES (47,45,'2026-01-01',100001,'Payment reference','Payment info')",
    "INSERT INTO deposits VALUES (48,45,'2026-01-01',85000,'Deposit info')",
    "INSERT INTO billing VALUES (49,45,'2026-01-01','2026-01-31',17500,20000,'Billing info')",
]
NEW_TABLES = ["invoices", "tenants", "leases", "rents", "payments", "deposits", "billing"]


def fixture(version):
    db = sqlite3.connect(":memory:")
    db.executescript(SQL[0])
    db.executescript(DATA)
    for i in range(1, version):
        db.executescript(SQL[i])
        if i <= len(INSERTS):
            db.execute(INSERTS[i - 1])
            db.execute("UPDATE imo_identity SET last_id=?", (42 + i,))
        else:
            db.execute("UPDATE invoices SET allocatable=1")
        db.execute(f"PRAGMA user_version = {i + 1}")
        db.commit()
    return db


for version in range(1, 10):
    db = fixture(version)
    before = snapshot(db)
    migrate(db)
    expected = dict(before)
    for t in NEW_TABLES[version - 1:]:
        expected[t] = []
    if 2 <= version < 9:
        expected["invoices"] = [row + (0,) for row in before["invoices"]]
    assert snapshot(db) == expected, version
    assert db.execute("PRAGMA user_version").fetchone() == (9,)
    assert not db.execute("PRAGMA foreign_key_check").fetchall()
    # Reopening an up-to-date database requires no DDL.
    migrate(db)
    assert snapshot(db) == expected
    db.close()

# A new database follows the same migration chain, with no synthetic user rows.
fresh = sqlite3.connect(":memory:")
fresh.executescript(SQL[0])
migrate(fresh)
upgraded = fixture(8)
migrate(upgraded)
assert fresh.execute("PRAGMA table_info(invoices)").fetchall() == upgraded.execute(
    "PRAGMA table_info(invoices)").fetchall()
assert fresh.execute("SELECT COUNT(*) FROM invoices").fetchone() == (0,)
fresh.close()
upgraded.close()

db = fixture(8)
migrate(db)
assert db.execute("SELECT allocatable FROM invoices").fetchone() == (0,)
db.execute("UPDATE invoices SET allocatable=1 WHERE id=43")
assert db.execute("SELECT allocatable FROM invoices WHERE id=43").fetchone() == (1,)
db.execute("UPDATE invoices SET allocatable=0 WHERE id=43")
assert db.execute("SELECT allocatable FROM invoices WHERE id=43").fetchone() == (0,)
db.execute("INSERT INTO invoices (id,building_id,invoice_number,invoice_date,due_date,"
           "supplier,amount_centi,info) VALUES (50,2,'RE-2','2026','','Supplier',1,'')")
assert db.execute("SELECT allocatable FROM invoices WHERE id=50").fetchone() == (0,)
assert db.execute("SELECT amount_centi FROM payments").fetchone() == (100001,)
for invalid in [
    "UPDATE invoices SET allocatable=2",
    "UPDATE invoices SET allocatable=-1",
    "UPDATE invoices SET allocatable=0.5",
    "UPDATE invoices SET allocatable='yes'",
    "UPDATE invoices SET allocatable=NULL",
    "DELETE FROM tenants WHERE id=44",
    "DELETE FROM leases WHERE id=45",
    "INSERT INTO rents VALUES (50,45,'2026-01-01',1,1,'')",
    "INSERT INTO payments VALUES (50,999,'2026-01-01',1,'','')",
    "INSERT INTO deposits VALUES (50,45,'2026-01-01',0,'')",
    "INSERT INTO billing VALUES (50,45,'2026-01-01','2026-01-31',-1,0,'')",
]:
    try:
        db.execute(invalid)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError(invalid)
db.close()

# Force failure late in a version-2 upgrade; newly added tables and column roll back.
db = fixture(2)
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
    raise AssertionError("Corrupt database migrated")
assert snapshot(db) == old
assert db.execute("PRAGMA user_version").fetchone() == (2,)
db.close()
print("PASS: SQLite migrations v1..v9, legacy invoices, Boolean flags, exact cents, FK constraints and rollback")
