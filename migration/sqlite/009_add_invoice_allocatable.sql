ALTER TABLE invoices ADD COLUMN allocatable INTEGER NOT NULL DEFAULT 0
    CHECK (typeof(allocatable) = 'integer' AND allocatable IN (0, 1));
