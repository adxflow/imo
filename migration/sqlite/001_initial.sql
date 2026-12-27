CREATE TABLE imo_identity ( singleton INTEGER PRIMARY KEY CHECK(singleton = 1), last_id INTEGER NOT NULL CHECK(typeof(last_id) = 'integer' AND last_id >= 0));
INSERT INTO imo_identity (singleton, last_id) VALUES (1, 0);
CREATE TABLE properties ( id INTEGER PRIMARY KEY CHECK(id > 0), name TEXT NOT NULL);
CREATE TABLE buildings ( id INTEGER PRIMARY KEY CHECK(id > 0), property_id INTEGER NOT NULL REFERENCES properties(id) ON DELETE RESTRICT, name TEXT NOT NULL, street TEXT NOT NULL, postal_code TEXT NOT NULL, city TEXT NOT NULL);
CREATE INDEX buildings_property ON buildings(property_id);
CREATE TABLE units ( id INTEGER PRIMARY KEY CHECK(id > 0), building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT, name TEXT NOT NULL, area_centi INTEGER NOT NULL CHECK(typeof(area_centi) = 'integer' AND area_centi > 0), floor_number INTEGER NOT NULL, info TEXT NOT NULL);
CREATE INDEX units_building ON units(building_id);
CREATE TABLE metertypes ( id INTEGER PRIMARY KEY CHECK(id > 0), name TEXT NOT NULL, measurement_unit TEXT NOT NULL);
CREATE TABLE building_meters ( id INTEGER PRIMARY KEY CHECK(id > 0), building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL REFERENCES metertypes(id) ON DELETE RESTRICT, meter_number TEXT NOT NULL, installed_at TEXT NOT NULL, removed_at TEXT NOT NULL, info TEXT NOT NULL);
CREATE INDEX building_meters_building ON building_meters(building_id);
CREATE INDEX building_meters_type ON building_meters(metertype_id);
CREATE TABLE unit_meters ( id INTEGER PRIMARY KEY CHECK(id > 0), unit_id INTEGER NOT NULL REFERENCES units(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL REFERENCES metertypes(id) ON DELETE RESTRICT, meter_number TEXT NOT NULL, installed_at TEXT NOT NULL, removed_at TEXT NOT NULL, info TEXT NOT NULL);
CREATE INDEX unit_meters_unit ON unit_meters(unit_id);
CREATE INDEX unit_meters_type ON unit_meters(metertype_id);
CREATE TABLE building_meter_readings ( id INTEGER PRIMARY KEY CHECK(id > 0), building_meter_id INTEGER NOT NULL REFERENCES building_meters(id) ON DELETE RESTRICT, reading_date TEXT NOT NULL, reading_value_units INTEGER NOT NULL CHECK(typeof(reading_value_units) = 'integer' AND reading_value_units >= 0), UNIQUE(building_meter_id, reading_date));
CREATE TABLE unit_meter_readings ( id INTEGER PRIMARY KEY CHECK(id > 0), unit_meter_id INTEGER NOT NULL REFERENCES unit_meters(id) ON DELETE RESTRICT, reading_date TEXT NOT NULL, reading_value_units INTEGER NOT NULL CHECK(typeof(reading_value_units) = 'integer' AND reading_value_units >= 0), UNIQUE(unit_meter_id, reading_date));

PRAGMA application_id = 1229803313;
PRAGMA user_version = 1;
