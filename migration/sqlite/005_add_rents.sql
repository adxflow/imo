CREATE TABLE rents (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT,
 rent_month TEXT NOT NULL,
 base_rent_centi INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND base_rent_centi >= 0),
 service_charges_centi INTEGER NOT NULL CHECK(typeof(service_charges_centi) = 'integer' AND service_charges_centi >= 0),
 info TEXT NOT NULL,
 UNIQUE(lease_id, rent_month));
CREATE INDEX rents_lease ON rents(lease_id);
