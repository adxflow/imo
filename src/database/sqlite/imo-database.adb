with Ada.Exceptions;
with Ada.Task_Identification; use Ada.Task_Identification;
with NATDB.Backend.Selected;

package body IMO.Database is
   DB_Instance : aliased NATDB.Backend.Selected.Database_Type;
   Owner : Task_Id := Null_Task_Id;
   Temporary : Boolean := False;
   Temporary_Last_Id : NATDB.Backend.Integer_Type := 0;

   Application_Id : constant NATDB.Backend.Integer_Type := 16#494D4F31#;
   Schema_Version : constant NATDB.Backend.Integer_Type := 10;

   function Read_Number (DB : in out NATDB.Backend.Connection_Type'Class; SQL : String) return NATDB.Backend.Integer_Type is
      Stmt : Statement_Type'Class := DB.Prepare (SQL);
      Value : NATDB.Backend.Integer_Type;
   begin
      Stmt.Execute;
      if not Stmt.Next then
         raise Data_Error with "Missing SQLite schema value";
      end if;
      Value := Stmt.Get (1);
      if Stmt.Next then
         raise Data_Error with "Multiple SQLite schema values";
      end if;
      return Value;
   end Read_Number;

   procedure Create_Schema (DB : in out NATDB.Backend.Connection_Type'Class) is
   begin
      DB.Execute
        ("CREATE TABLE imo_identity ( singleton INTEGER PRIMARY KEY CHECK(singleton = 1), last_id " &
         "INTEGER NOT NULL CHECK(typeof(last_id) = 'integer' AND last_id >= 0))");
      DB.Execute ("INSERT INTO imo_identity (singleton, last_id) VALUES (1, 0)");
      DB.Execute ("CREATE TABLE properties ( id INTEGER PRIMARY KEY CHECK(id > 0), name TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE buildings ( id INTEGER PRIMARY KEY CHECK(id > 0), property_id INTEGER NOT " &
         "NULL REFERENCES properties(id) ON DELETE RESTRICT, name TEXT NOT NULL, street TEXT NOT " &
         "NULL, postal_code TEXT NOT NULL, city TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX buildings_property ON buildings(property_id)");
      DB.Execute
        ("CREATE TABLE units ( id INTEGER PRIMARY KEY CHECK(id > 0), building_id INTEGER NOT NULL " &
         "REFERENCES buildings(id) ON DELETE RESTRICT, name TEXT NOT NULL, area_centi INTEGER NOT " &
         "NULL CHECK(typeof(area_centi) = 'integer' AND area_centi > 0), floor_number INTEGER NOT " &
         "NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX units_building ON units(building_id)");
      DB.Execute
        ("CREATE TABLE metertypes ( id INTEGER PRIMARY KEY CHECK(id > 0), name TEXT NOT NULL, " &
         "measurement_unit TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE building_meters ( id INTEGER PRIMARY KEY CHECK(id > 0), building_id INTEGER " &
         "NOT NULL REFERENCES buildings(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL " &
         "REFERENCES metertypes(id) ON DELETE RESTRICT, meter_number TEXT NOT NULL, installed_at " &
         "TEXT NOT NULL, removed_at TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX building_meters_building ON building_meters(building_id)");
      DB.Execute ("CREATE INDEX building_meters_type ON building_meters(metertype_id)");
      DB.Execute
        ("CREATE TABLE unit_meters ( id INTEGER PRIMARY KEY CHECK(id > 0), unit_id INTEGER NOT " &
         "NULL REFERENCES units(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL REFERENCES " &
         "metertypes(id) ON DELETE RESTRICT, meter_number TEXT NOT NULL, installed_at TEXT NOT " &
         "NULL, removed_at TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX unit_meters_unit ON unit_meters(unit_id)");
      DB.Execute ("CREATE INDEX unit_meters_type ON unit_meters(metertype_id)");
      DB.Execute
        ("CREATE TABLE building_meter_readings ( id INTEGER PRIMARY KEY CHECK(id > 0), " &
         "building_meter_id INTEGER NOT NULL REFERENCES building_meters(id) ON DELETE RESTRICT, " &
         "reading_date TEXT NOT NULL, reading_value_units INTEGER NOT NULL " &
         "CHECK(typeof(reading_value_units) = 'integer' AND reading_value_units >= 0), " &
         "UNIQUE(building_meter_id, reading_date))");
      DB.Execute
        ("CREATE TABLE unit_meter_readings ( id INTEGER PRIMARY KEY CHECK(id > 0), unit_meter_id " &
         "INTEGER NOT NULL REFERENCES unit_meters(id) ON DELETE RESTRICT, reading_date TEXT NOT " &
         "NULL, reading_value_units INTEGER NOT NULL CHECK(typeof(reading_value_units) = 'integer' " &
         "AND reading_value_units >= 0), UNIQUE(unit_meter_id, reading_date))");
      DB.Execute
        ("CREATE TABLE invoices ( id INTEGER PRIMARY KEY CHECK(id > 0), building_id INTEGER NOT " &
         "NULL REFERENCES buildings(id) ON DELETE RESTRICT, invoice_number TEXT NOT NULL, " &
         "invoice_date TEXT NOT NULL, due_date TEXT NOT NULL, supplier TEXT NOT NULL, amount_centi " &
         "INTEGER NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0), info TEXT " &
         "NOT NULL, allocatable INTEGER NOT NULL DEFAULT 0 CHECK(typeof(allocatable) = 'integer' " &
         "AND allocatable IN (0, 1)))");
      DB.Execute ("CREATE INDEX invoices_building ON invoices(building_id)");
      DB.Execute
        ("CREATE TABLE tenants ( id INTEGER PRIMARY KEY CHECK(id > 0), salutation TEXT NOT NULL, " &
         "first_name TEXT NOT NULL, last_name TEXT NOT NULL, email TEXT NOT NULL, phone TEXT NOT " &
         "NULL, account_name TEXT NOT NULL, iban TEXT NOT NULL, bic TEXT NOT NULL, info TEXT NOT " &
         "NULL)");
      DB.Execute
        ("CREATE TABLE leases ( id INTEGER PRIMARY KEY CHECK(id > 0), unit_id INTEGER NOT NULL " &
         "REFERENCES units(id) ON DELETE RESTRICT, tenant_id INTEGER NOT NULL REFERENCES " &
         "tenants(id) ON DELETE RESTRICT, start_date TEXT NOT NULL, end_date TEXT NOT NULL, " &
         "base_rent_centi INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND " &
         "base_rent_centi >= 0), service_charges_centi INTEGER NOT NULL " &
         "CHECK(typeof(service_charges_centi) = 'integer' AND service_charges_centi >= 0), " &
         "deposit_centi INTEGER NOT NULL CHECK(typeof(deposit_centi) = 'integer' AND deposit_centi " &
         ">= 0), info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX leases_unit ON leases(unit_id)");
      DB.Execute ("CREATE INDEX leases_tenant ON leases(tenant_id)");
      DB.Execute
        ("CREATE TABLE rents ( id INTEGER PRIMARY KEY CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, rent_month TEXT NOT NULL, base_rent_centi " &
         "INTEGER NOT NULL CHECK(typeof(base_rent_centi) = 'integer' AND base_rent_centi >= 0), " &
         "service_charges_centi INTEGER NOT NULL CHECK(typeof(service_charges_centi) = 'integer' " &
         "AND service_charges_centi >= 0), info TEXT NOT NULL, UNIQUE(lease_id, rent_month))");
      DB.Execute ("CREATE INDEX rents_lease ON rents(lease_id)");
      DB.Execute
        ("CREATE TABLE payments ( id INTEGER PRIMARY KEY CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, entry_date TEXT NOT NULL, amount_centi INTEGER " &
         "NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi > 0), payment_reference " &
         "TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX payments_lease ON payments(lease_id)");
      DB.Execute
        ("CREATE TABLE deposits ( id INTEGER PRIMARY KEY CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, entry_date TEXT NOT NULL, amount_centi INTEGER " &
         "NOT NULL CHECK(typeof(amount_centi) = 'integer' AND amount_centi <> 0), info TEXT NOT " &
         "NULL)");
      DB.Execute ("CREATE INDEX deposits_lease ON deposits(lease_id)");
      DB.Execute
        ("CREATE TABLE billing ( id INTEGER PRIMARY KEY CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, start_date TEXT NOT NULL, end_date TEXT NOT " &
         "NULL, costs_centi INTEGER NOT NULL CHECK(typeof(costs_centi) = 'integer' AND costs_centi " &
         ">= 0), prepayments_centi INTEGER NOT NULL CHECK(typeof(prepayments_centi) = 'integer' " &
         "AND prepayments_centi >= 0), info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX billing_lease ON billing(lease_id)");
      DB.Execute ("PRAGMA application_id = 1229803313");
      DB.Execute ("PRAGMA user_version = 10");
   end Create_Schema;

   function Last_Id (DB : in out NATDB.Backend.Connection_Type'Class)
      return NATDB.Backend.Integer_Type is
     (Read_Number (DB, "SELECT last_id FROM imo_identity WHERE singleton = 1"));

   procedure Initialize_Schema
     (DB : in out NATDB.Backend.Connection_Type'Class;
      Initial_Last_Id : NATDB.Backend.Integer_Type) is
      File_Id, Version : NATDB.Backend.Integer_Type;
   begin
      if Read_Number (DB, "PRAGMA foreign_keys") /= 1 then
         raise Data_Error with "SQLite foreign keys are not enabled";
      end if;
      DB.Execute ("BEGIN IMMEDIATE");
      begin
         File_Id := Read_Number (DB, "PRAGMA application_id");
         Version := Read_Number (DB, "PRAGMA user_version");
         if File_Id = 0 and Version = 0 then
            if Read_Number (DB, "SELECT count(*) FROM sqlite_master") /= 0 then
               raise Data_Error with "Refusing to initialize an unrelated SQLite database";
            end if;
            Create_Schema (DB);
            if Initial_Last_Id > 0 then
               declare
                  Stmt : Statement_Type'Class :=
                    DB.Prepare ("UPDATE imo_identity SET last_id = ? WHERE singleton = 1");
               begin
                  Stmt.Set (1, Initial_Last_Id);
                  Stmt.Execute;
               end;
            end if;
         elsif File_Id = Application_Id and then Version = 9 then
            raise Data_Error with
              "IMO schema 9 requires migration/sqlite/010_natdb_time.py";
         elsif File_Id /= Application_Id or else Version /= Schema_Version then
            raise Data_Error with "Unsupported IMO database schema (no automatic migration)";
         end if;
         if Read_Number (DB, "SELECT last_id FROM imo_identity WHERE singleton = 1") < 0 then
            raise Data_Error with "Invalid IMO identity sequence";
         end if;
         declare
            Stmt : Statement_Type'Class := DB.Prepare ("PRAGMA foreign_key_check");
         begin
            Stmt.Execute;
            if Stmt.Next then
               raise Data_Error with "IMO SQLite relationship integrity check failed";
            end if;
         end;
         DB.Commit;
      exception
         when others =>
            DB.Rollback;
            raise;
      end;
   end Initialize_Schema;

   function Is_Initialized return Boolean is (Owner /= Null_Task_Id);

   function Connection return not null NATDB.Backend.Connection_Access is
   begin
      if not Is_Initialized or else Owner /= Current_Task or else not DB_Instance.Is_Open then
         raise State_Error with "IMO database is not initialized on this task";
      end if;
      return DB_Instance'Access;
   end Connection;

   procedure Begin_Write is
      Active : NATDB.Backend.Connection_Type'Class renames Connection.all;
   begin
      -- Reserve the SQLite writer before reading or writing.
      Active.Execute ("BEGIN IMMEDIATE");
   end Begin_Write;

   procedure Initialize (Location : String) is
   begin
      if Is_Initialized or else DB_Instance.Is_Open then
         raise State_Error with "IMO is already initialized";
      end if;
      if Location = "" then
         raise Data_Error with "Empty database filename";
      end if;

      DB_Instance.Open (Location);
      begin
         Initialize_Schema
           (DB_Instance, (if Location = ":memory:" then Temporary_Last_Id else 0));
      exception
         when others =>
            DB_Instance.Close;
            raise;
      end;
      Temporary := Location = ":memory:";
      Owner := Current_Task;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error |
               NATDB.Backend.Connection_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
   end Initialize;

   procedure Initialize is
   begin
      Initialize (":memory:");
   end Initialize;

   procedure Shutdown is
   begin
      if Is_Initialized then
         if Owner /= Current_Task then
            raise State_Error with "IMO database belongs to another task";
         end if;
         if DB_Instance.Is_Open then
            if Temporary then
               Temporary_Last_Id := Last_Id (DB_Instance);
            end if;
            DB_Instance.Close;
         end if;
         Temporary := False;
         Owner := Null_Task_Id;
      end if;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Shutdown;
end IMO.Database;
