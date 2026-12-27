CREATE TABLE billing (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT,
 start_date TEXT NOT NULL,
 end_date TEXT NOT NULL,
 costs_centi INTEGER NOT NULL CHECK(typeof(costs_centi) = 'integer' AND costs_centi >= 0),
 prepayments_centi INTEGER NOT NULL CHECK(typeof(prepayments_centi) = 'integer' AND prepayments_centi >= 0),
 info TEXT NOT NULL);
CREATE INDEX billing_lease ON billing(lease_id);
