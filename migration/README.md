# Historical SQLite migration SQL

These files document the old schema evolution through version 9. They are
retained for historical reference only. The current IMO.Database implementation
does not run migrations or ALTER TABLE on existing databases. It creates
the complete version-9 schema for an empty database and rejects older or
unknown schema versions. Keep original database files backed up; do not
apply the historical scripts automatically.
