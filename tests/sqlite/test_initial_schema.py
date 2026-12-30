"""SQL-only validation of the initial schema and all typed mappings."""
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATABASE = ROOT / "src" / "database"


def run():
    source = (DATABASE / "sqlite" / "imo-database.adb").read_text()
    spec = (DATABASE / "imo-database.ads").read_text()
    assert not (DATABASE / "imo-database.adb").exists()
    assert not (DATABASE / "driver").exists()
    assert "NATDB.Backend.Selected" not in spec
    assert "BEGIN IMMEDIATE" not in spec
    assert "IMO.Database.Driver" not in source
    assert "BEGIN IMMEDIATE" in source
    create = source.split("procedure Create_Schema", 1)[1].split("end Create_Schema;", 1)[0]
    commands = [
        "".join(re.findall(r'"([^"]*)"', expr))
        for expr in re.findall(r'DB\.Execute\s*\((.*?)\);', create, re.S)
    ]
    assert commands and all("ALTER TABLE" not in sql for sql in commands)
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA foreign_keys = ON")
    db.execute("BEGIN IMMEDIATE")
    for sql in commands:
        db.execute(sql)
    db.commit()
    assert db.execute("PRAGMA user_version").fetchone() == (11,)
    assert db.execute("PRAGMA application_id").fetchone() == (0x494D4F31,)
    assert db.execute("PRAGMA foreign_keys").fetchone() == (1,)
    assert db.execute("PRAGMA foreign_key_check").fetchall() == []
    tables = set()
    for path in DATABASE.glob("imo-database-*.adb"):
        text = path.read_text()
        match = re.search(r'Table_Name\s*=>\s*"([^"]+)"', text)
        if not match:
            continue
        table = match.group(1)
        columns = re.search(r'Columns\s*=>\s*"([^"]+)"', text).group(1).split(", ")
        schema_columns = [row[1] for row in db.execute(f"PRAGMA table_info({table})")]
        assert schema_columns == ["id", *columns], (table, schema_columns, columns)
        assert sorted(map(int, re.findall(r'Read_\w+ \(DB, (\d+)\)', text))) == list(range(1, len(columns) + 2))
        assert sorted(map(int, re.findall(r'Bind \(DB, (\d+),', text))) == list(range(1, len(columns) + 1))
        tables.add(table)
    assert len(tables) == 15
    assert {row[0] for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'")} == tables | {"imo_identity"}
    db.execute("BEGIN IMMEDIATE")
    db.execute("UPDATE imo_identity SET last_id=last_id+1 WHERE singleton=1")
    db.execute("INSERT INTO properties (id, name) VALUES (?, ?)", (1, "rollback"))
    db.rollback()
    assert db.execute("SELECT last_id FROM imo_identity").fetchone() == (0,)
    assert db.execute("SELECT count(*) FROM properties").fetchone() == (0,)
    try:
        db.execute("INSERT INTO buildings (id, property_id, name, street, postal_code, city) VALUES (1, 999, '', '', '', '')")
    except sqlite3.IntegrityError:
        db.rollback()
    else:
        raise AssertionError("foreign key accepted")
    db.close()
    print("PASS: initial SQLite schema, 15 typed mappings, one-based columns, rollback and foreign keys")


if __name__ == "__main__":
    run()
