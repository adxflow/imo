with Ada.Calendar.Formatting;
with Ada.Command_Line;
with Ada.Directories;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Interfaces.C;
with System;
with IMO;
with IMO.Application;
with IMO.Application.SQLite;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;
with IMO.Building_Meters; use IMO.Building_Meters;
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;

with IMO.Invoices;
with IMO.Tenants;

procedure Test_SQLite is
   package C renames Interfaces.C;
   use type C.int;
   use type System.Address;

   -- Test-only fault injection, through a separate native connection while
   -- IMO is shut down. No storage escape hatch is added to the Public API.
   function Native_Open (Filename : System.Address; DB : access System.Address;
                         Flags : C.int; VFS : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_open_v2";
   function Native_Exec (DB, Command, Callback, Arg, Error : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_exec";
   function Native_Close (DB : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_close";

   P, P2, Retry, Final_Property : Property_Type;
   B, B2 : Building_Type;
   U, U2 : Unit_Type;
   M, M2 : Metertype_Type;
   BM, BM2 : Building_Meter_Type;
   BR, BR2 : Building_Meter_Reading_Type;
   UM, UM2 : Unit_Meter_Type;
   UR, UR2 : Unit_Meter_Reading_Type;
   Invoice, Invoice_2 : IMO.Invoices.Invoice_Type;
   Invoice_Id : Id_Type;
   Snapshot : Property_List_Type;
   Properties : Property_List_Type;
   P_Id, B_Id, U_Id, M_Id, BM_Id, BR_Id, UM_Id, UR_Id : Id_Type;
   Installed : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Time_Of
                  (2026, 1, 1, 0, 0, 0, 0.123456789, Time_Zone => 0));
   Reading_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Time_Of
                  (2026, 2, 1, 12, 34, 56, 0.987654321, Time_Zone => 0));
   Exact_Reading : constant Reading_Type := 12345678901234.1234;
   Info : constant String := "UTF-8: Ä & '" & Character'Val (0) & "tail";

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Raw_Execute (Filename, Command : String) is
      File_Buffer : aliased constant C.char_array := C.To_C (Filename);
      SQL_Buffer : aliased constant C.char_array := C.To_C (Command);
      DB : aliased System.Address := System.Null_Address;
      Open_Code, Exec_Code, Close_Code : C.int;
   begin
      Open_Code := Native_Open (File_Buffer'Address, DB'Access, 6, System.Null_Address);
      if Open_Code /= 0 then
         if DB /= System.Null_Address then
            Close_Code := Native_Close (DB);
            Check (Close_Code = 0, "Test native close failed");
         end if;
         raise Program_Error with "Test native open failed";
      end if;
      Exec_Code := Native_Exec (DB, SQL_Buffer'Address, System.Null_Address,
                                System.Null_Address, System.Null_Address);
      Close_Code := Native_Close (DB);
      Check (Exec_Code = 0 and Close_Code = 0, "Test native SQL failed");
   end Raw_Execute;

   function Read_File (Filename : String) return String is
      File : File_Type;
      Content : Unbounded_String;
   begin
      Open (File, In_File, Filename);
      while not End_Of_File (File) loop
         Append (Content, Get_Line (File) & ASCII.LF);
      end loop;
      Close (File);
      return To_String (Content);
   exception
      when others =>
         if Is_Open (File) then Close (File); end if;
         raise;
   end Read_File;

   procedure Check_Lists (Expected : Natural; Include_Invoices : Boolean := True) is
      Buildings : Building_List_Type;
      Units : Unit_List_Type;
      Types : Metertype_List_Type;
      BMs : Building_Meter_List_Type;
      BRs : Building_Meter_Reading_List_Type;
      UMs : Unit_Meter_List_Type;
      URs : Unit_Meter_Reading_List_Type;
      Invoices : IMO.Invoices.Invoice_List_Type;
   begin
      Properties.Load;
      Buildings.Load;
      Units.Load;
      Types.Load;
      BMs.Load;
      BRs.Load;
      UMs.Load;
      URs.Load;
      Invoices.Load;
      Check (Properties.Count = Expected and Buildings.Count = Expected and Units.Count = Expected
             and Types.Count = Expected and BMs.Count = Expected and BRs.Count = Expected
             and UMs.Count = Expected and URs.Count = Expected and Invoices.Count = (if Include_Invoices then Expected else 0),
             "Unexpected SQL list count");
   end Check_Lists;

begin
   Check (Ada.Command_Line.Argument_Count in 1 .. 2, "Supply a temporary database filename");
   declare
      Path : constant String := Ada.Command_Line.Argument (1);
   begin
      if Ada.Command_Line.Argument_Count = 2 and then
        Ada.Command_Line.Argument (2) in "migrate_v2" | "migrate_v8"
      then
         Check (not Ada.Directories.Exists (Path), "Migration fixture must be new");
         Raw_Execute (Path, Read_File ("migration/sqlite/001_initial.sql"));
         Raw_Execute (Path, Read_File ("tests/sqlite/fixtures/v1_data.sql"));
         Raw_Execute (Path, Read_File ("migration/sqlite/002_add_invoices.sql"));
         Raw_Execute (Path, "INSERT INTO invoices VALUES (43,2,'Legacy invoice'," &
                      "'2026-01-01 00:00:00|0.0|0','1901-01-01 00:00:00|0.0|0'," &
                      "'Legacy supplier',12345,'Legacy info');" &
                      "UPDATE imo_identity SET last_id=43; PRAGMA user_version=2");
         if Ada.Command_Line.Argument (2) = "migrate_v8" then
            Raw_Execute (Path, Read_File ("migration/sqlite/003_add_tenants.sql"));
            Raw_Execute (Path, Read_File ("migration/sqlite/004_add_leases.sql"));
            Raw_Execute (Path, Read_File ("migration/sqlite/005_add_rents.sql"));
            Raw_Execute (Path, Read_File ("migration/sqlite/006_add_payments.sql"));
            Raw_Execute (Path, Read_File ("migration/sqlite/007_add_deposits.sql"));
            Raw_Execute (Path, Read_File ("migration/sqlite/008_add_billing.sql"));
            Raw_Execute (Path, "PRAGMA user_version=8");
         end if;
         IMO.Application.SQLite.Initialize (Path);
         Check_Lists (1);
         Invoice.Open (43);
         Check (Invoice.Get_Number = "Legacy invoice" and Invoice.Get_Amount = 123.45
                and Invoice.Get_Supplier = "Legacy supplier" and Invoice.Get_Info = "Legacy info"
                and not Invoice.Get_Allocatable,
                "Migration lost invoice or default flag");
         declare
            Tenant : IMO.Tenants.Tenant_Type;
            Tenants : IMO.Tenants.Tenant_List_Type;
         begin
            Tenants.Load;
            Check (Tenants.Is_Empty, "New tenant table is not empty");
            Tenant.Create;
            Tenant.Set_Last_Name ("First tenant");
            Tenant.Save;
            Check (Tenant.Get_Id = 44, "Migration reset identity sequence");
         end;
         Invoice.Set_Allocatable (True);
         Invoice.Save;
         IMO.Application.Shutdown;
         IMO.Application.SQLite.Initialize (Path);
         Invoice_2.Open (43);
         Check (Invoice_2.Get_Allocatable and Invoice_2.Get_Amount = 123.45,
                "Migrated invoice flag did not persist after reopen");
         IMO.Application.Shutdown;
         Put_Line ("PASS: test_sqlite " & Ada.Command_Line.Argument (2));
         return;
      elsif Ada.Command_Line.Argument_Count = 2 and then
        Ada.Command_Line.Argument (2) = "migrate"
      then
         Check (not Ada.Directories.Exists (Path), "Migration fixture must be new");
         Raw_Execute (Path, Read_File ("migration/sqlite/001_initial.sql"));
         Raw_Execute (Path, Read_File ("tests/sqlite/fixtures/v1_data.sql"));
         IMO.Application.SQLite.Initialize (Path);
         Check_Lists (1, Include_Invoices => False);
         P.Open (1); B.Open (2); U.Open (3); M.Open (4);
         BM.Open (5); BR.Open (6); UM.Open (7); UR.Open (8);
         Check (P.Get_Name = "Legacy property" and B.Get_Name = "Legacy building"
                and B.Get_Postal_Code = "01234" and U.Get_Area = 85.50
                and U.Get_Floor = -1 and M.Get_Unit = "m3"
                and BM.Get_Number = "B-1" and BR.Get_Value = 12.3456
                and UM.Get_Number = "U-1" and UR.Get_Value = 4.5678,
                "Migration modified legacy data");
         Invoice.Create (B);
         Invoice.Set_Number ("Migrated"); Invoice.Set_Supplier ("Supplier");
         Invoice.Set_Date (Installed); Invoice.Set_Amount (0.01); Invoice.Save;
         Check (Invoice.Get_Id = 43, "Migration reset identity sequence");
         IMO.Application.Shutdown;
         IMO.Application.SQLite.Initialize (Path);
         Check_Lists (1);
         Invoice_2.Open (43);
         Check (Invoice_2.Get_Amount = 0.01 and Invoice_2.Get_Due_Date = No_Time
                and not Invoice_2.Get_Allocatable,
                "Migrated database did not persist invoice");
         IMO.Application.Shutdown;
         -- Try a migration with a broken legacy foreign key. Its DDL and
         -- version must roll back so a repaired version-1 file can migrate.
         Check (not Ada.Directories.Exists (Path & ".broken"), "Broken fixture must be new");
         Raw_Execute (Path & ".broken", Read_File ("migration/sqlite/001_initial.sql"));
         Raw_Execute (Path & ".broken", Read_File ("tests/sqlite/fixtures/v1_data.sql"));
         Raw_Execute (Path & ".broken", "PRAGMA foreign_keys = OFF; UPDATE units SET building_id=999");
         begin
            IMO.Application.SQLite.Initialize (Path & ".broken");
            raise Program_Error with "Broken legacy database migrated";
         exception
            when IMO.Data_Error => null;
         end;
         Check (not IMO.Application.Is_Initialized, "Failed migration left context active");
         Raw_Execute (Path & ".broken", "UPDATE units SET building_id=2");
         IMO.Application.SQLite.Initialize (Path & ".broken");
         Check_Lists (1, Include_Invoices => False);
         IMO.Application.Shutdown;
         Put_Line ("PASS: test_sqlite version 1 migration");
         return;
      elsif Ada.Command_Line.Argument_Count = 2 then
         Check (Ada.Command_Line.Argument (2) = "verify", "Unknown test mode");
         IMO.Application.SQLite.Initialize (Path);
         Properties.Load;
         Check (Properties.Count = 1 and then Properties.First_Element.Id = 11
                and then To_String (Properties.First_Element.Name) = "Final",
                "Committed data missing in a separate process");
         IMO.Application.Shutdown;
         Put_Line ("PASS: test_sqlite separate-process persistence");
         return;
      end if;
      Check (not Ada.Directories.Exists (Path)
             and not Ada.Directories.Exists (Path & ".foreign"),
             "Refusing to overwrite an existing test database");

      Raw_Execute (Path & ".foreign", "CREATE TABLE unrelated (id INTEGER)");
      begin
         IMO.Application.SQLite.Initialize (Path & ".foreign");
         raise Program_Error with "Unrelated database was initialized";
      exception
         when IMO.Data_Error => null;
      end;
      Check (not IMO.Application.Is_Initialized, "Failed initialize left context active");
      Raw_Execute (Path & ".foreign", "DROP TABLE unrelated");

      IMO.Application.SQLite.Initialize (Path);
      Check_Lists (0);
      P.Create; P.Set_Name ("First"); P.Save;
      B.Create (P); B.Set_Name ("Building"); B.Set_Street ("Street"); B.Save;
      U.Create (B); U.Set_Name ("Unit"); U.Set_Area (85.50); U.Save;
      M.Create; M.Set_Name ("Water"); M.Set_Unit ("m3"); M.Save;
      BM.Create (B, M); BM.Set_Number ("B-1"); BM.Set_Installed_At (Installed); BM.Save;
      BR.Create (BM); BR.Set_Date (Reading_Date); BR.Set_Value (1.0); BR.Save;
      UM.Create (U, M); UM.Set_Number ("U-1"); UM.Set_Installed_At (Installed); UM.Save;
      UR.Create (UM); UR.Set_Date (Reading_Date); UR.Set_Value (2.0); UR.Save;
      Invoice.Create (B); Invoice.Set_Number ("RE-1");
      Invoice.Set_Date (Installed); Invoice.Set_Supplier ("Supplier");
      Invoice.Set_Amount (12.34);
      Check (not Invoice.Get_Allocatable, "Default invoice flag");
      Invoice.Save; Invoice_Id := Invoice.Get_Id;
      Check (Invoice_Id = 9, "Invoice identity not global");
      P_Id := P.Get_Id; B_Id := B.Get_Id; U_Id := U.Get_Id; M_Id := M.Get_Id;
      BM_Id := BM.Get_Id; BR_Id := BR.Get_Id; UM_Id := UM.Get_Id; UR_Id := UR.Get_Id;
      Check (P_Id = 1 and B_Id = 2 and U_Id = 3 and M_Id = 4 and BM_Id = 5
             and BR_Id = 6 and UM_Id = 7 and UR_Id = 8, "SQL IDs are not global");
      Check_Lists (1);
      Snapshot.Load;

      -- Exercise the UPDATE path of every generic instance, including an
      -- unchanged-value update and exact large decimal/fractional values.
      P.Set_Name ("O'Brien"); P.Save; P.Save;
      B.Set_Postal_Code ("01234"); B.Set_City ("Test city"); B.Save;
      U.Set_Area (1234567890.12); U.Set_Floor (-1); U.Set_Info (Info); U.Save;
      M.Set_Name ("Cold water"); M.Save;
      BM.Set_Info ("Building info"); BM.Set_Removed_At (Reading_Date); BM.Save;
      BR.Set_Value (Exact_Reading); BR.Save;
      UM.Set_Info ("Unit info"); UM.Save;
      UR.Set_Value (12.3456); UR.Save;
      Invoice.Set_Amount (9999999999999999.99);
      Invoice.Set_Allocatable (True);
      Invoice.Set_Info (Info); Invoice.Set_Due_Date (Reading_Date); Invoice.Save;
      Check (Invoice.Get_Id = Invoice_Id, "Invoice update changed ID");
      Check_Lists (1);
      Check (P.Get_Id = P_Id and B.Get_Id = B_Id and U.Get_Id = U_Id and M.Get_Id = M_Id
             and BM.Get_Id = BM_Id and BR.Get_Id = BR_Id and UM.Get_Id = UM_Id
             and UR.Get_Id = UR_Id, "SQL update changed identities");
      Check (To_String (Snapshot.First_Element.Name) = "First", "Detached snapshot mutated");
      IMO.Application.Shutdown;

      -- A native storage error AFTER identity allocation must roll back both
      -- changes and leave the draft reusable with no assigned identity.
      Raw_Execute (Path, "CREATE TRIGGER test_rejected_insert BEFORE INSERT ON properties " &
                         "WHEN NEW.name = 'blocked' BEGIN SELECT RAISE(ABORT, 'test failure'); END");
      IMO.Application.SQLite.Initialize (Path);
      Check_Lists (1);
      begin
         P.Save;
         raise Program_Error with "Stale SQL object accepted after reopen";
      exception
         when IMO.State_Error => null;
      end;

      P2.Open (P_Id); B2.Open (B_Id); U2.Open (U_Id); M2.Open (M_Id);
      BM2.Open (BM_Id); BR2.Open (BR_Id); UM2.Open (UM_Id); UR2.Open (UR_Id);
      Invoice_2.Open (Invoice_Id);
      Check (Invoice_2.Get_Building_Id = B_Id and Invoice_2.Get_Number = "RE-1"
             and Invoice_2.Get_Supplier = "Supplier" and Invoice_2.Get_Date = Installed
             and Invoice_2.Get_Due_Date = Reading_Date
             and Invoice_2.Get_Amount = 9999999999999999.99 and Invoice_2.Get_Info = Info
             and Invoice_2.Get_Allocatable,
             "Invoice SQL round trip lost values");
      Check (P2.Get_Name = "O'Brien" and B2.Get_Property_Id = P_Id
             and B2.Get_Postal_Code = "01234" and B2.Get_City = "Test city"
             and U2.Get_Building_Id = B_Id and U2.Get_Area = 1234567890.12
             and U2.Get_Floor = -1 and U2.Get_Info = Info
             and M2.Get_Name = "Cold water" and M2.Get_Unit = "m3"
             and BM2.Get_Building_Id = B_Id and BM2.Get_Metertype_Id = M_Id
             and BM2.Get_Installed_At = Installed and BM2.Get_Removed_At = Reading_Date
             and BM2.Get_Info = "Building info"
             and BR2.Get_Building_Meter_Id = BM_Id and BR2.Get_Date = Reading_Date
             and BR2.Get_Value = Exact_Reading
             and UM2.Get_Unit_Id = U_Id and UM2.Get_Metertype_Id = M_Id
             and UM2.Get_Installed_At = Installed and UM2.Get_Removed_At = No_Time
             and UM2.Get_Info = "Unit info" and UR2.Get_Unit_Meter_Id = UM_Id
             and UR2.Get_Date = Reading_Date and UR2.Get_Value = 12.3456,
             "SQL record round trip lost values");
      declare
         Invoices : IMO.Invoices.Invoice_List_Type;
      begin
         Invoices.Load;
         Check (Invoices.First_Element.Allocatable, "True flag in SQLite list");
         Invoice_2.Set_Allocatable (False);
         Invoice_2.Save;
         Invoices.Load;
         Check (not Invoices.First_Element.Allocatable, "False update in SQLite list");
      end;
      Retry.Create;
      Retry.Set_Name ("blocked");
      begin
         Retry.Save;
         raise Program_Error with "Native failed insert accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Check (Retry.Get_Id = No_Id, "Failed transaction assigned an ID");
      Check_Lists (1);
      Retry.Set_Name ("Retried");
      Retry.Save;
      Check (Retry.Get_Id = 10, "Failed transaction consumed an ID");
      Properties.Load;
      Check (Properties.Count = 2, "Retry did not insert exactly one property");

      begin
         P2.Delete;
         raise Program_Error with "Parent with children deleted";
      exception
         when IMO.Data_Error => null;
      end;
      UR2.Delete; UM2.Delete; BR2.Delete; BM2.Delete;
      U2.Delete;
      begin
         B2.Delete;
         raise Program_Error with "Building with invoice deleted";
      exception
         when IMO.Data_Error => null;
      end;
      Invoice_2.Delete; B2.Delete; P2.Delete; M2.Delete; Retry.Delete;
      Check_Lists (0);
      begin
         P2.Open (P_Id);
         raise Program_Error with "Deleted SQL property reopened";
      exception
         when IMO.Not_Found => null;
      end;
      IMO.Application.Shutdown;
      Raw_Execute (Path, "DROP TRIGGER test_rejected_insert");

      -- Memory remains an independent optional store and uses the same API.
      IMO.Application.Initialize;
      Check_Lists (0);
      IMO.Application.Shutdown;
      IMO.Application.SQLite.Initialize (Path);
      Check_Lists (0);
      Final_Property.Create;
      Final_Property.Set_Name ("Final");
      Final_Property.Save;
      Check (Final_Property.Get_Id = 11, "Deleted persistent IDs were reused");
      IMO.Application.Shutdown;
      Check (not IMO.Application.Is_Initialized, "SQL shutdown left context active");
   end;
   Put_Line ("PASS: test_sqlite");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_SQLite;
