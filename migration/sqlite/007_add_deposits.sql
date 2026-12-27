CREATE TABLE deposits (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT,
 entry_date TEXT NOT NULL,
 amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi <> 0),
 info TEXT NOT NULL);
CREATE INDEX deposits_lease ON deposits(lease_id);
