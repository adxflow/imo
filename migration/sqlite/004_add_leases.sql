CREATE TABLE leases (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 unit_id INTEGER NOT NULL REFERENCES units(id) ON DELETE RESTRICT,
 tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE RESTRICT,
 start_date TEXT NOT NULL,
 end_date TEXT NOT NULL,
 base_rent_centi INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND base_rent_centi >= 0),
 service_charges_centi INTEGER NOT NULL CHECK(typeof(service_charges_centi) = 'integer' AND service_charges_centi >= 0),
 deposit_centi INTEGER NOT NULL CHECK(typeof(deposit_centi) = 'integer' AND deposit_centi >= 0),
 info TEXT NOT NULL);
CREATE INDEX leases_unit ON leases(unit_id);
CREATE INDEX leases_tenant ON leases(tenant_id);
