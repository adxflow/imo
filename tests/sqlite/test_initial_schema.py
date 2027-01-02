"""SQL-only validation of the initial schema and all typed mappings."""
import re
import sqlite3
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATABASE = ROOT / "src" / "database"


def schema_commands(version=17):
    source = (DATABASE / "sqlite" / "imo-database.adb").read_text()
    create = source.split("procedure Create_Schema", 1)[1].split("end Create_Schema;", 1)[0]
    commands = [
        "".join(re.findall(r'"([^"]*)"', expr))
        for expr in re.findall(r'DB\.Execute\s*\((.*?)\);', create, re.S)
    ]
    if version < 17:
        commands = [sql.replace(", bank_transaction_id INTEGER REFERENCES bank_transactions(id) ON DELETE RESTRICT", "")
                    if sql.startswith("CREATE TABLE invoices ") else sql
                    for sql in commands if "CREATE UNIQUE INDEX invoices_bank_transaction" not in sql]
        commands = [sql.replace("PRAGMA user_version = 17", f"PRAGMA user_version = {version}") for sql in commands]
    if version < 16:
        commands = [sql.replace(", bank_transaction_id INTEGER REFERENCES bank_transactions(id) ON DELETE RESTRICT", "")
                    for sql in commands if "CREATE UNIQUE INDEX payments_bank_transaction" not in sql]
    if version < 15:
        commands = [sql for sql in commands if not any(name in sql for name in ("bank_accounts", "bank_transactions"))]
    return commands


def run():
    source = (DATABASE / "sqlite" / "imo-database.adb").read_text()
    spec = (DATABASE / "imo-database.ads").read_text()
    assert not (DATABASE / "imo-database.adb").exists()
    assert not (DATABASE / "driver").exists()
    assert "NATDB.Backend.Selected" not in spec
    assert "BEGIN IMMEDIATE" not in spec
    assert "IMO.Database.Driver" not in source
    assert "BEGIN IMMEDIATE" in source
    commands = schema_commands()
    assert commands and all("ALTER TABLE" not in sql for sql in commands)
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA foreign_keys = ON")
    db.execute("BEGIN IMMEDIATE")
    for sql in commands:
        db.execute(sql)
    db.commit()
    assert db.execute("PRAGMA user_version").fetchone() == (17,)
    assert db.execute("PRAGMA application_id").fetchone() == (0x494D4F31,)
    assert db.execute("PRAGMA foreign_keys").fetchone() == (1,)
    assert db.execute("PRAGMA foreign_key_check").fetchall() == []
    # Check the INSERT template actually used by the shared Ada storage body.
    # Preparing with one parameter per mapped field catches an extra placeholder
    # even when the Ada compiler is unavailable.
    storage = (DATABASE / "imo-database-storage.adb").read_text()
    parameter_formula = re.search(
        r'Parameters : constant String := Ada\.Strings\.Fixed\."\*" '
        r'\(Count(?: - (\d+))?, "\?, "\) & "\?";', storage)
    assert parameter_formula, "Review the INSERT parameter test after changing the template"
    parameter_offset = int(parameter_formula.group(1) or 0)
    insert_parts = re.search(r'Insert_SQL : constant String :=\s*(.*?);', storage, re.S).group(1)
    tables = set()
    records = {record.attrib["name"].lower(): record
               for record in ET.parse(ROOT / "schema.xml").getroot().findall("record")}
    matched = set()
    field_count = 0
    for path in DATABASE.glob("imo-database-*.adb"):
        text = path.read_text()
        match = re.search(r'Table_Name\s*=>\s*"([^"]+)"', text)
        if not match:
            continue
        table = match.group(1)
        columns = re.search(r'Columns\s*=>\s*"([^"]+)"', text).group(1).split(", ")
        schema_columns = [row[1] for row in db.execute(f"PRAGMA table_info({table})")]
        assert schema_columns == ["id", *columns], (table, schema_columns, columns)
        record_name = path.stem[len("imo-database-"):]
        fields = [child.attrib["name"] for child in records[record_name] if child.tag in ("id", "field")]
        assert schema_columns == [field.lower() for field in fields], (table, fields, schema_columns)
        matched.add(record_name)
        field_count += len(fields)
        assert sorted(map(int, re.findall(r'Read_\w+ \(DB, (\d+)\)', text))) == list(range(1, len(columns) + 2))
        assert sorted(map(int, re.findall(r'Bind \(DB, (\d+),', text))) == list(range(1, len(columns) + 1))
        count = len(columns)
        parameters = "?, " * (count - parameter_offset) + "?"
        parts = {"Table_Name": table, "Columns": ", ".join(columns),
                 "Parameters": parameters}
        insert_sql = "".join(parts.get(part.strip(), part.strip()[1:-1])
                             for part in insert_parts.split("&"))
        db.execute("EXPLAIN " + insert_sql, (None,) * count).fetchall()
        tables.add(table)
    assert len(tables) == 17 and matched == set(records) and field_count == 116
    for table in tables:
        ddl = db.execute("SELECT sql FROM sqlite_master WHERE name=?", (table,)).fetchone()[0]
        assert "INTEGER PRIMARY KEY AUTOINCREMENT" in ddl, table
        assert "GLOB" not in ddl and "instr(" not in ddl, table
        assert ddl.count("CHECK(") == (2 if table in ("invoices", "bank_transactions") else 1), table
    assert {row[0] for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'")} == tables | {"sqlite_sequence"}
    db.execute("BEGIN IMMEDIATE")
    db.execute("INSERT INTO properties (name) VALUES (?)", ("rollback",))
    db.rollback()
    assert db.execute("SELECT seq FROM sqlite_sequence WHERE name='properties'").fetchone() is None
    assert db.execute("SELECT count(*) FROM properties").fetchone() == (0,)
    try:
        db.execute("INSERT INTO buildings (id, property_id, name, street, postal_code, city) VALUES (1, 999, '', '', '', '')")
    except sqlite3.IntegrityError:
        db.rollback()
    else:
        raise AssertionError("foreign key accepted")
    db.close()
    print("PASS: initial SQLite schema, 17 typed mappings, all 116 XML field names, one-based columns, INSERT placeholders, rollback and foreign keys")


if __name__ == "__main__":
    run()
