#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 tests/sqlite/test_initial_schema.py
python3 tests/sqlite/test_time_migration.py
python3 tests/sqlite/test_decimal_migration.py
python3 tests/sqlite/test_field_names_migration.py
python3 tests/sqlite/test_table_ids_migration.py
python3 tests/sqlite/test_decimal_constraints_migration.py
python3 tests/sqlite/test_bank_migration.py
python3 tests/sqlite/test_payment_bank_migration.py
python3 tests/sqlite/test_invoice_bank_migration.py
for mode in enabled disabled; do
    echo "SQLite assertions: $mode"
    ./build-sqlite.sh -XIMO_ASSERTIONS="$mode" -XNAT_ASSERTIONS="$mode"
    ./bin/test_sqlite "$work/$mode.imo"
    ./bin/test_sqlite "$work/$mode.imo" verify
    ./bin/test_rental_sqlite "$work/$mode-rental.imo"
    python3 tests/sqlite/test_time_migration.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/011_decimal_text.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/012_field_names.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/013_table_ids.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/014_decimal_constraints.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/015_bank.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/016_payment_bank_transaction.py "$work/$mode-migrated.imo"
    python3 migration/sqlite/017_invoice_bank_transaction.py "$work/$mode-migrated.imo"
    ./bin/test_sqlite "$work/$mode-migrated.imo" migrated
done
