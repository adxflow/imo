-- Synthetic version-1 records with global IDs and a deliberately advanced sequence.
PRAGMA foreign_keys = ON;
INSERT INTO properties VALUES (1, 'Legacy property');
INSERT INTO buildings VALUES (2, 1, 'Legacy building', 'Street 1', '01234', 'City');
INSERT INTO units VALUES (3, 2, 'Legacy unit', 8550, -1, 'Unit info');
INSERT INTO metertypes VALUES (4, 'Water', 'm3');
INSERT INTO building_meters VALUES (5, 2, 4, 'B-1', '2026-01-01 00:00:00|0.0|0', '1901-01-01 00:00:00|0.0|0', 'B info');
INSERT INTO building_meter_readings VALUES (6, 5, '2026-02-01 00:00:00|0.0|0', 123456);
INSERT INTO unit_meters VALUES (7, 3, 4, 'U-1', '2026-01-01 00:00:00|0.0|0', '1901-01-01 00:00:00|0.0|0', 'U info');
INSERT INTO unit_meter_readings VALUES (8, 7, '2026-02-01 00:00:00|0.0|0', 45678);
UPDATE imo_identity SET last_id = 42 WHERE singleton = 1;
