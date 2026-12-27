CREATE TABLE invoices (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT,
 invoice_number TEXT NOT NULL, invoice_date TEXT NOT NULL,
 due_date TEXT NOT NULL, supplier TEXT NOT NULL,
 amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0),
 info TEXT NOT NULL);
CREATE INDEX invoices_building ON invoices(building_id);
