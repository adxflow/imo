"""Regression tests for the explicit v12 -> v13 automatic IDs migration."""

from contextlib import closing
from pathlib import Path
import runpy
import sqlite3
import tempfile

import test_field_names_migration as fields
import test_time_migration as legacy
from test_initial_schema import schema_commands

ROOT = Path(__file__).resolve().parents[2]
MIGRATION = runpy.run_path(str(ROOT / "migration/sqlite/013_table_ids.py"))
migrate = MIGRATION["migrate"]
TABLES = MIGRATION["TABLES"]


def fixture(path):
    fields.fixture(path)
    fields.migrate(path)
    # The previous global counter can remain above all live IDs after deletions.
    # Also preserve a manually inserted ID that exceeds the old counter.
    with closing(sqlite3.connect(path)) as db, db:
        db.execute("UPDATE imo_identity SET last_id=50")
        db.execute("INSERT INTO properties (id, name) VALUES (77, 'External')")


def success(path):
    before = legacy.snapshot(path)
    count, backup = migrate(path)
    assert count == 15 and backup == path.with_name(path.name + ".v12.bak")
    assert legacy.snapshot(backup) == before
    with closing(sqlite3.connect(backup)) as old, closing(sqlite3.connect(path)) as new, \
            closing(sqlite3.connect(":memory:")) as fresh:
        assert new.execute("PRAGMA user_version").fetchone() == (13,)
        assert new.execute("PRAGMA application_id").fetchone() == (MIGRATION["APPLICATION_ID"],)
        MIGRATION["check_integrity"](new)
        for sql in schema_commands():
            fresh.execute(sql)
        assert fields.schema(new) == fields.schema(fresh)
        assert new.execute("SELECT name FROM sqlite_master WHERE name='imo_identity'").fetchone() is None
        sequences = dict(new.execute("SELECT name, seq FROM sqlite_sequence"))
        assert set(sequences) == set(TABLES)
        for table in TABLES:
            assert new.execute(f"PRAGMA table_info({table})").fetchall() == old.execute(
                f"PRAGMA table_info({table})").fetchall()
            assert new.execute(f"SELECT * FROM {table} ORDER BY id").fetchall() == old.execute(
                f"SELECT * FROM {table} ORDER BY id").fetchall()
            assert new.execute(f"PRAGMA foreign_key_list({table})").fetchall() == old.execute(
                f"PRAGMA foreign_key_list({table})").fetchall()
            assert sequences[table] == (77 if table == "properties" else 50)
        new.execute("PRAGMA foreign_keys=ON")

        # Use the same raw INSERT without an identity that SQL tools use.
        # Verify an automatically generated identity for all 15 tables,
        # including tables whose business constraints involve a date/month.
        for table in TABLES:
            columns = [row[1] for row in new.execute(f"PRAGMA table_info({table})") if row[1] != "id"]
            values = list(new.execute(f"SELECT {', '.join(columns)} FROM {table} ORDER BY id LIMIT 1").fetchone())
            if table in ("building_meter_readings", "unit_meter_readings"):
                values[columns.index("date")] = "2026-03-01 00:00:00.000000000"
            if table == "rents":
                values[columns.index("month")] = "2026-03-01 00:00:00.000000000"
            cursor = new.execute(f"INSERT INTO {table} ({', '.join(columns)}) VALUES "
                                 f"({', '.join('?' for _ in columns)})", values)
            assert cursor.lastrowid == sequences[table] + 1, table
            assert new.execute("SELECT last_insert_rowid()").fetchone() == (cursor.lastrowid,)
            assert new.execute(f"SELECT * FROM {table} WHERE id=?", (cursor.lastrowid,)).fetchone() is not None
        new.commit()

        # Independent sequences persist, do not consume rolled-back IDs and
        # never automatically reuse a successfully inserted/deleted identity.
        assert new.execute("INSERT INTO properties(name) VALUES ('rollback')").lastrowid == 79
        new.rollback()
        assert new.execute("INSERT INTO properties(name) VALUES ('delete')").lastrowid == 79
        new.execute("DELETE FROM properties WHERE id=79")
        new.commit()
        assert new.execute("INSERT INTO properties(name) VALUES ('next')").lastrowid == 80
        new.commit()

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
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        path = root / "complete.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as wal:
            wal.execute("PRAGMA journal_mode=WAL")
            wal.execute("UPDATE properties SET name='WAL content' WHERE id=1")
            wal.commit()
            success(path)
        # Collision in the final table rebuild proves earlier DDL and data
        # changes roll back transactionally, including sqlite_sequence.
        path = root / "rollback.db"
        failure(path, "CREATE TABLE imo_v13_billing (id INTEGER)", "already exists")
        assert legacy.snapshot(path.with_name(path.name + ".v12.bak")) == legacy.snapshot(path)
        failure(root / "version.db", "PRAGMA user_version=11", "expected an IMO")
        failure(root / "application.db", "PRAGMA application_id=1", "expected an IMO")
        failure(root / "dependency.db", "CREATE VIEW old_counter AS SELECT last_id FROM imo_identity",
                "depends on removed imo_identity")
        path = root / "backup.db"
        fixture(path)
        backup = path.with_name(path.name + ".v12.bak")
        backup.write_bytes(b"keep")
        before = legacy.snapshot(path)
        try:
            migrate(path)
        except FileExistsError:
            pass
        else:
            raise AssertionError("existing backup overwritten")
        assert backup.read_bytes() == b"keep" and legacy.snapshot(path) == before

        path = root / "custom.db"
        fixture(path)
        with closing(sqlite3.connect(path)) as db, db:
            db.execute("CREATE VIEW names AS SELECT name FROM properties")
            db.execute("CREATE INDEX property_name ON properties(name)")
            db.execute("CREATE TRIGGER name_guard BEFORE UPDATE OF name ON properties "
                       "WHEN NEW.name='' BEGIN SELECT RAISE(ABORT, 'guard'); END")
        migrate(path)
        with closing(sqlite3.connect(path)) as db:
            assert db.execute("SELECT * FROM names ORDER BY name").fetchall() == db.execute(
                "SELECT name FROM properties ORDER BY name").fetchall()
            assert db.execute("PRAGMA index_info(property_name)").fetchone()[2] == "name"
            try:
                db.execute("UPDATE properties SET name=''")
            except sqlite3.IntegrityError as exc:
                assert "guard" in str(exc)
            else:
                raise AssertionError("trigger lost during migration")

    print("PASS: v12 -> v13 all 15 automatic ID sequences, existing rows and IDs, "
          "foreign keys, constraints, external inserts, independent sequences, "
          "WAL backup, custom schema dependencies, idempotence and rollback")


if __name__ == "__main__":
    run()
