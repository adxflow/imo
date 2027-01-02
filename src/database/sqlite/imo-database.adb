with Ada.Exceptions;
with Ada.Task_Identification; use Ada.Task_Identification;
with NAT.Database.Backend.Selected;

package body IMO.Database is
   DB_Instance : aliased NAT.Database.Backend.Selected.Database_Type;
   Owner : Task_Id := Null_Task_Id;

   Application_Id : constant NAT.Database.Backend.Integer_Type := 16#494D4F31#;
   Schema_Version : constant NAT.Database.Backend.Integer_Type := 17;

   function Read_Number (DB : in out NAT.Database.Backend.Connection_Type'Class; SQL : String) return NAT.Database.Backend.Integer_Type is
      Stmt : Statement_Type'Class := DB.Prepare (SQL);
      Value : NAT.Database.Backend.Integer_Type;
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

   procedure Create_Schema (DB : in out NAT.Database.Backend.Connection_Type'Class) is
   begin
      DB.Execute ("CREATE TABLE properties ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), name TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE buildings ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), property_id INTEGER NOT NULL " &
         "REFERENCES properties(id) ON DELETE RESTRICT, name TEXT NOT NULL, street TEXT NOT NULL, " &
         "postal_code TEXT NOT NULL, city TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX buildings_property ON buildings(property_id)");
      DB.Execute
        ("CREATE TABLE units ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), building_id INTEGER NOT NULL " &
         "REFERENCES buildings(id) ON DELETE RESTRICT, name TEXT NOT NULL, area TEXT NOT NULL, floor INTEGER NOT " &
         "NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX units_building ON units(building_id)");
      DB.Execute
        ("CREATE TABLE metertypes ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), name TEXT NOT NULL, " &
         "unit TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE building_meters ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), building_id INTEGER NOT " &
         "NULL REFERENCES buildings(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL REFERENCES " &
         "metertypes(id) ON DELETE RESTRICT, number TEXT NOT NULL, installed_at TEXT NOT NULL, " &
         "removed_at TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX building_meters_building ON building_meters(building_id)");
      DB.Execute ("CREATE INDEX building_meters_type ON building_meters(metertype_id)");
      DB.Execute
        ("CREATE TABLE unit_meters ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), unit_id INTEGER NOT NULL " &
         "REFERENCES units(id) ON DELETE RESTRICT, metertype_id INTEGER NOT NULL REFERENCES " &
         "metertypes(id) ON DELETE RESTRICT, number TEXT NOT NULL, installed_at TEXT NOT NULL, " &
         "removed_at TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX unit_meters_unit ON unit_meters(unit_id)");
      DB.Execute ("CREATE INDEX unit_meters_type ON unit_meters(metertype_id)");
      DB.Execute
        ("CREATE TABLE building_meter_readings ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), " &
         "building_meter_id INTEGER NOT NULL REFERENCES building_meters(id) ON DELETE RESTRICT, date TEXT NOT NULL, " &
         "value TEXT NOT NULL, UNIQUE(building_meter_id, date))");
      DB.Execute
        ("CREATE TABLE unit_meter_readings ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), unit_meter_id " &
         "INTEGER NOT NULL REFERENCES unit_meters(id) ON DELETE RESTRICT, date TEXT NOT NULL, value TEXT NOT NULL, " &
         "UNIQUE(unit_meter_id, date))");
      DB.Execute
        ("CREATE TABLE invoices ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), building_id INTEGER NOT NULL " &
         "REFERENCES buildings(id) ON DELETE RESTRICT, number TEXT NOT NULL, date TEXT NOT NULL, due_date TEXT NOT " &
         "NULL, supplier TEXT NOT NULL, amount TEXT NOT NULL, info TEXT NOT NULL, allocatable INTEGER NOT NULL " &
         "DEFAULT 0 CHECK(typeof(allocatable) = 'integer' AND allocatable IN (0, 1)), bank_transaction_id INTEGER " &
         "REFERENCES bank_transactions(id) ON DELETE RESTRICT)");
      DB.Execute ("CREATE INDEX invoices_building ON invoices(building_id)");
      DB.Execute ("CREATE UNIQUE INDEX invoices_bank_transaction ON invoices(bank_transaction_id)");
      DB.Execute
        ("CREATE TABLE tenants ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), salutation TEXT NOT NULL, " &
         "first_name TEXT NOT NULL, last_name TEXT NOT NULL, email TEXT NOT NULL, phone TEXT NOT NULL, " &
         "account_name TEXT NOT NULL, iban TEXT NOT NULL, bic TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE leases ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), unit_id INTEGER NOT NULL " &
         "REFERENCES units(id) ON DELETE RESTRICT, tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE " &
         "RESTRICT, start_date TEXT NOT NULL, end_date TEXT NOT NULL, base_rent TEXT NOT NULL, service_charges TEXT " &
         "NOT NULL, deposit TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX leases_unit ON leases(unit_id)");
      DB.Execute ("CREATE INDEX leases_tenant ON leases(tenant_id)");
      DB.Execute
        ("CREATE TABLE rents ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, month TEXT NOT NULL, base_rent TEXT NOT NULL, service_charges " &
         "TEXT NOT NULL, info TEXT NOT NULL, UNIQUE(lease_id, month))");
      DB.Execute ("CREATE INDEX rents_lease ON rents(lease_id)");
      DB.Execute
        ("CREATE TABLE payments ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, date TEXT NOT NULL, amount TEXT NOT NULL, reference TEXT NOT " &
         "NULL, info TEXT NOT NULL, bank_transaction_id INTEGER REFERENCES bank_transactions(id) ON DELETE RESTRICT)");
      DB.Execute ("CREATE UNIQUE INDEX payments_bank_transaction ON payments(bank_transaction_id)");
      DB.Execute ("CREATE INDEX payments_lease ON payments(lease_id)");
      DB.Execute
        ("CREATE TABLE deposits ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, date TEXT NOT NULL, amount TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX deposits_lease ON deposits(lease_id)");
      DB.Execute
        ("CREATE TABLE billing ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), lease_id INTEGER NOT NULL " &
         "REFERENCES leases(id) ON DELETE RESTRICT, start_date TEXT NOT NULL, end_date TEXT NOT NULL, costs TEXT " &
         "NOT NULL, prepayments TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute ("CREATE INDEX billing_lease ON billing(lease_id)");
      DB.Execute
        ("CREATE TABLE bank_accounts ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), name TEXT NOT NULL, " &
         "bank_name TEXT NOT NULL, account_holder TEXT NOT NULL, iban TEXT NOT NULL UNIQUE, bic TEXT NOT NULL, " &
         "currency TEXT NOT NULL, info TEXT NOT NULL)");
      DB.Execute
        ("CREATE TABLE bank_transactions ( id INTEGER PRIMARY KEY AUTOINCREMENT CHECK(id > 0), " &
         "bank_account_id INTEGER NOT NULL REFERENCES bank_accounts(id) ON DELETE RESTRICT, " &
         "booking_date TEXT NOT NULL, value_date TEXT NOT NULL, booking_text TEXT NOT NULL, purpose TEXT NOT NULL, " &
         "creditor_id TEXT NOT NULL, mandate_reference TEXT NOT NULL, end_to_end_reference TEXT NOT NULL, " &
         "counterparty_name TEXT NOT NULL, counterparty_iban TEXT NOT NULL, counterparty_bic TEXT NOT NULL, " &
         "amount TEXT NOT NULL, currency TEXT NOT NULL, booked INTEGER NOT NULL " &
         "CHECK(typeof(booked) = 'integer' AND booked IN (0, 1)))");
      DB.Execute ("CREATE INDEX bank_transactions_account ON bank_transactions(bank_account_id)");
      DB.Execute ("PRAGMA application_id = 1229803313");
      DB.Execute ("PRAGMA user_version = 17");
   end Create_Schema;

   procedure Initialize_Schema (DB : in out NAT.Database.Backend.Connection_Type'Class) is
      File_Id, Version : NAT.Database.Backend.Integer_Type;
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
         elsif File_Id = Application_Id and then Version = 9 then
            raise Data_Error with
              "IMO schema 9 requires migration/sqlite/010_natdb_time.py";
         elsif File_Id = Application_Id and then Version = 10 then
            raise Data_Error with
              "IMO schema 10 requires migration/sqlite/011_decimal_text.py";
         elsif File_Id = Application_Id and then Version = 11 then
            raise Data_Error with
              "IMO schema 11 requires migration/sqlite/012_field_names.py";
         elsif File_Id = Application_Id and then Version = 12 then
            raise Data_Error with
              "IMO schema 12 requires migration/sqlite/013_table_ids.py";
         elsif File_Id = Application_Id and then Version = 13 then
            raise Data_Error with
              "IMO schema 13 requires migration/sqlite/014_decimal_constraints.py";
         elsif File_Id = Application_Id and then Version = 14 then
            raise Data_Error with
              "IMO schema 14 requires migration/sqlite/015_bank.py";
         elsif File_Id = Application_Id and then Version = 15 then
            raise Data_Error with
              "IMO schema 15 requires migration/sqlite/016_payment_bank_transaction.py";
         elsif File_Id = Application_Id and then Version = 16 then
            raise Data_Error with
              "IMO schema 16 requires migration/sqlite/017_invoice_bank_transaction.py";
         elsif File_Id /= Application_Id or else Version /= Schema_Version then
            raise Data_Error with "Unsupported IMO database schema (no automatic migration)";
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

   function Connection return not null NAT.Database.Backend.Connection_Access is
   begin
      if not Is_Initialized or else Owner /= Current_Task or else not DB_Instance.Is_Open then
         raise State_Error with "IMO database is not initialized on this task";
      end if;
      return DB_Instance'Access;
   end Connection;

   procedure Begin_Write is
      Active : NAT.Database.Backend.Connection_Type'Class renames Connection.all;
   begin
      -- Reserve the SQLite writer before reading or writing.
      Active.Execute ("BEGIN IMMEDIATE");
   end Begin_Write;

   function Last_Inserted_Id return Id_Type is
      DB : NAT.Database.Backend.Connection_Type'Class renames Connection.all;
      Value : constant NAT.Database.Backend.Integer_Type :=
        Read_Number (DB, "SELECT last_insert_rowid()");
   begin
      if Value <= 0 then
         raise Data_Error with "Invalid generated SQLite identity";
      end if;
      return Id_Type (Value);
   end Last_Inserted_Id;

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
         Initialize_Schema (DB_Instance);
      exception
         when others =>
            DB_Instance.Close;
            raise;
      end;
      Owner := Current_Task;
   exception
      when E : NAT.Database.Backend.Database_Error | NAT.Database.Backend.Statement_Error |
               NAT.Database.Backend.Connection_Error =>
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
            DB_Instance.Close;
         end if;
         Owner := Null_Task_Id;
      end if;
   exception
      when E : NAT.Database.Backend.Database_Error | NAT.Database.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NAT.Database.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Shutdown;
end IMO.Database;
