package body IMO.Backend.SQL.SQLite_Schema is
   use SQL_Drivers;

   -- Version 1, embedded so the executable needs no external schema file.
   -- Exact fixed-point values are scaled integers; times use the canonical
   -- SQL_Values encoding. The single sequence is shared across all tables.
   Application_Id : constant Long_Long_Integer := 16#494D4F31#; -- IMO1
   Schema_SQL : constant String :=
     "CREATE TABLE imo_identity (" &
     " singleton INTEGER PRIMARY KEY CHECK(singleton = 1)," &
     " last_id INTEGER NOT NULL CHECK(typeof(last_id) = 'integer' AND last_id >= 0));" &
     "INSERT INTO imo_identity (singleton, last_id) VALUES (1, 0);" &

     "CREATE TABLE properties (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " name TEXT NOT NULL);" &

     "CREATE TABLE buildings (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " property_id INTEGER NOT NULL REFERENCES properties(id) ON DELETE RESTRICT," &
     " name TEXT NOT NULL, street TEXT NOT NULL," &
     " postal_code TEXT NOT NULL, city TEXT NOT NULL);" &
     "CREATE INDEX buildings_property ON buildings(property_id);" &

     "CREATE TABLE units (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT," &
     " name TEXT NOT NULL, area_centi INTEGER NOT NULL" &
     " CHECK(typeof(area_centi) = 'integer' AND area_centi > 0)," &
     " floor_number INTEGER NOT NULL, info TEXT NOT NULL);" &
     "CREATE INDEX units_building ON units(building_id);" &

     "CREATE TABLE metertypes (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " name TEXT NOT NULL, measurement_unit TEXT NOT NULL);" &

     "CREATE TABLE building_meters (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT," &
     " metertype_id INTEGER NOT NULL REFERENCES metertypes(id) ON DELETE RESTRICT," &
     " meter_number TEXT NOT NULL, installed_at TEXT NOT NULL," &
     " removed_at TEXT NOT NULL, info TEXT NOT NULL);" &
     "CREATE INDEX building_meters_building ON building_meters(building_id);" &
     "CREATE INDEX building_meters_type ON building_meters(metertype_id);" &

     "CREATE TABLE unit_meters (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " unit_id INTEGER NOT NULL REFERENCES units(id) ON DELETE RESTRICT," &
     " metertype_id INTEGER NOT NULL REFERENCES metertypes(id) ON DELETE RESTRICT," &
     " meter_number TEXT NOT NULL, installed_at TEXT NOT NULL," &
     " removed_at TEXT NOT NULL, info TEXT NOT NULL);" &
     "CREATE INDEX unit_meters_unit ON unit_meters(unit_id);" &
     "CREATE INDEX unit_meters_type ON unit_meters(metertype_id);" &

     "CREATE TABLE building_meter_readings (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " building_meter_id INTEGER NOT NULL REFERENCES building_meters(id) ON DELETE RESTRICT," &
     " reading_date TEXT NOT NULL, reading_value_units INTEGER NOT NULL" &
     " CHECK(typeof(reading_value_units) = 'integer' AND reading_value_units >= 0)," &
     " UNIQUE(building_meter_id, reading_date));" &

     "CREATE TABLE unit_meter_readings (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " unit_meter_id INTEGER NOT NULL REFERENCES unit_meters(id) ON DELETE RESTRICT," &
     " reading_date TEXT NOT NULL, reading_value_units INTEGER NOT NULL" &
     " CHECK(typeof(reading_value_units) = 'integer' AND reading_value_units >= 0)," &
     " UNIQUE(unit_meter_id, reading_date));";

   -- Migration 1 -> 2: add invoices without modifying existing records.
   Invoice_SQL : constant String :=
     "CREATE TABLE invoices (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " building_id INTEGER NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT," &
     " invoice_number TEXT NOT NULL, invoice_date TEXT NOT NULL," &
     " due_date TEXT NOT NULL, supplier TEXT NOT NULL," &
     " amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0)," &
     " info TEXT NOT NULL);" &
     "CREATE INDEX invoices_building ON invoices(building_id);";

   Tenant_SQL : constant String :=
     "CREATE TABLE tenants (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " salutation TEXT NOT NULL," &
     " first_name TEXT NOT NULL," &
     " last_name TEXT NOT NULL," &
     " email TEXT NOT NULL," &
     " phone TEXT NOT NULL," &
     " account_name TEXT NOT NULL," &
     " iban TEXT NOT NULL," &
     " bic TEXT NOT NULL," &
     " info TEXT NOT NULL);";

   Lease_SQL : constant String :=
     "CREATE TABLE leases (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " unit_id INTEGER NOT NULL REFERENCES units(id) ON DELETE RESTRICT," &
     " tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE RESTRICT," &
     " start_date TEXT NOT NULL," &
     " end_date TEXT NOT NULL," &
     " base_rent_centi INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND base_rent_centi >= 0)," &
     " service_charges_centi INTEGER NOT NULL CHECK(typeof(service_charges_centi) = 'integer' AND service_charges_centi >= 0)," &
     " deposit_centi INTEGER NOT NULL CHECK(typeof(deposit_centi) = 'integer' AND deposit_centi >= 0)," &
     " info TEXT NOT NULL);" &
     "CREATE INDEX leases_unit ON leases(unit_id);" &
     "CREATE INDEX leases_tenant ON leases(tenant_id);";

   Rent_SQL : constant String :=
     "CREATE TABLE rents (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT," &
     " rent_month TEXT NOT NULL," &
     " base_rent_centi INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND base_rent_centi >= 0)," &
     " service_charges_centi INTEGER NOT NULL CHECK(typeof(service_charges_centi) = 'integer' AND service_charges_centi >= 0)," &
     " info TEXT NOT NULL," &
     " UNIQUE(lease_id, rent_month));" &
     "CREATE INDEX rents_lease ON rents(lease_id);";

   Payment_SQL : constant String :=
     "CREATE TABLE payments (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT," &
     " entry_date TEXT NOT NULL," &
     " amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0)," &
     " payment_reference TEXT NOT NULL," &
     " info TEXT NOT NULL);" &
     "CREATE INDEX payments_lease ON payments(lease_id);";

   Deposit_SQL : constant String :=
     "CREATE TABLE deposits (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT," &
     " entry_date TEXT NOT NULL," &
     " amount_centi INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi <> 0)," &
     " info TEXT NOT NULL);" &
     "CREATE INDEX deposits_lease ON deposits(lease_id);";

   Billing_SQL : constant String :=
     "CREATE TABLE billing (" &
     " id INTEGER PRIMARY KEY CHECK(id > 0)," &
     " lease_id INTEGER NOT NULL REFERENCES leases(id) ON DELETE RESTRICT," &
     " start_date TEXT NOT NULL," &
     " end_date TEXT NOT NULL," &
     " costs_centi INTEGER NOT NULL CHECK(typeof(costs_centi) = 'integer' AND costs_centi >= 0)," &
     " prepayments_centi INTEGER NOT NULL CHECK(typeof(prepayments_centi) = 'integer' AND prepayments_centi >= 0)," &
     " info TEXT NOT NULL);" &
     "CREATE INDEX billing_lease ON billing(lease_id);";

   Invoice_Allocatable_SQL : constant String :=
     "ALTER TABLE invoices ADD COLUMN allocatable INTEGER NOT NULL DEFAULT 0" &
     " CHECK (typeof(allocatable) = 'integer' AND allocatable IN (0, 1));";

   function Read_Number (DB : in out Connection_Type'Class; Command : String) return Long_Long_Integer is
      Result : Long_Long_Integer;
   begin
      DB.Prepare (Command);
      if DB.Step /= Row then raise Data_Error with "Missing SQLite schema value"; end if;
      Result := DB.Get_Integer (0);
      if DB.Step /= Done then raise Data_Error with "Multiple SQLite schema values"; end if;
      DB.Release;
      return Result;
   exception
      when others =>
         DB.Release;
         raise;
   end Read_Number;

   procedure Initialize (DB : in out Connection_Type'Class) is
      File_Id, Version : Long_Long_Integer;
   begin
      if Read_Number (DB, "PRAGMA foreign_keys") /= 1 then
         raise Data_Error with "SQLite foreign keys are not enabled";
      end if;
      DB.Begin_Write;
      begin
         File_Id := Read_Number (DB, "PRAGMA application_id");
         Version := Read_Number (DB, "PRAGMA user_version");
         if File_Id = 0 and Version = 0 then
            if Read_Number (DB, "SELECT count(*) FROM sqlite_master") /= 0 then
               raise Data_Error with "Refusing to initialize an unrelated SQLite database";
            end if;
            DB.Execute (Schema_SQL);
            DB.Execute ("PRAGMA application_id = 1229803313");
            Version := 1;
         elsif File_Id /= Application_Id or else Version not in 1 .. 9 then
            raise Data_Error with "Unsupported IMO SQLite database format";
         end if;
         if Version = 1 then
            DB.Execute (Invoice_SQL);
         end if;
         if Version < 3 then
            DB.Execute (Tenant_SQL);
         end if;
         if Version < 4 then
            DB.Execute (Lease_SQL);
         end if;
         if Version < 5 then
            DB.Execute (Rent_SQL);
         end if;
         if Version < 6 then
            DB.Execute (Payment_SQL);
         end if;
         if Version < 7 then
            DB.Execute (Deposit_SQL);
         end if;
         if Version < 8 then
            DB.Execute (Billing_SQL);
         end if;
         if Version < 9 then
            DB.Execute (Invoice_Allocatable_SQL);
         end if;
         if Read_Number (DB, "SELECT last_id FROM imo_identity WHERE singleton = 1") < 0 then
            raise Data_Error with "Invalid IMO identity sequence";
         end if;
         DB.Prepare ("PRAGMA foreign_key_check");
         if DB.Step /= Done then raise Data_Error with "IMO SQLite relationship integrity check failed"; end if;
         DB.Release;
         if Version < 9 then
            DB.Execute ("PRAGMA user_version = 9");
         end if;
         DB.Commit_Write;
      exception
         when others =>
            DB.Release;
            DB.Rollback_Write;
            raise;
      end;
   end Initialize;
end IMO.Backend.SQL.SQLite_Schema;
