CREATE TABLE payments (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT,
 entry_date TEXT NOT NULL,
 amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0),
 payment_reference TEXT NOT NULL,
 info TEXT NOT NULL);
CREATE INDEX payments_lease ON payments(lease_id);
