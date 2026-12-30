with Ada.Calendar.Formatting;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;
with IMO.Building_Meters; use IMO.Building_Meters;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;

procedure Test_Meters is
   Property : Property_Type;
   Building : Building_Type;
   Unit : Unit_Type;
   Kind : Metertype_Type;
   BM : Building_Meter_Type;
   UM : Unit_Meter_Type;
   BR, Duplicate : Building_Meter_Reading_Type;
   UR : Unit_Meter_Reading_Type;
   Kinds : Metertype_List_Type;
   BMs : Building_Meter_List_Type;
   UMs : Unit_Meter_List_Type;
   BRs : Building_Meter_Reading_List_Type;
   URs : Unit_Meter_Reading_List_Type;
   Start_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-01-01 00:00:00", Time_Zone => 0));
   Reading_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-02-01 00:00:00", Time_Zone => 0));

   Earlier_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2025-12-31 00:00:00", Time_Zone => 0));
   Later_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-02-02 00:00:00", Time_Zone => 0));

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;
   Kinds.Load;
   BMs.Load;
   UMs.Load;
   BRs.Load;
   URs.Load;
   Check (Kinds.Is_Empty and BMs.Is_Empty and UMs.Is_Empty
          and BRs.Is_Empty and URs.Is_Empty, "empty metering store");

   Property.Create;
   Property.Set_Name ("Property A");
   Property.Save;
   Building.Create (Property);
   Building.Set_Name ("Building A");
   Building.Save;
   Unit.Create (Building);
   Unit.Set_Name ("Unit A");
   Unit.Set_Area (85.50);
   Unit.Save;

   Kind.Create;
   Kind.Set_Name ("Water");
   begin
      Kind.Save;
      raise Program_Error with "empty measurement unit accepted";
   exception
      when IMO.Data_Error => null;
   end;
   begin
      BM.Create (Building, Kind);
      raise Program_Error with "unsaved metertype accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Kind.Set_Unit ("m3");
   Kind.Save;
   BM.Create (Building, Kind);
   BM.Set_Number ("B-1");
   begin
      BM.Save;
      raise Program_Error with "missing installation date accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Check (BM.Get_Id = No_Id, "failed save assigned an identity");
   BM.Set_Installed_At (Start_Date);
   BM.Set_Number ("   ");
   begin
      BM.Save;
      raise Program_Error with "blank building meter number accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BM.Set_Number ("B-1");
   BM.Set_Removed_At (Earlier_Date);
   begin
      BM.Save;
      raise Program_Error with "building meter removal before installation accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BM.Set_Removed_At (No_Time);
   BM.Save;
   UM.Create (Unit, Kind);
   UM.Set_Number ("U-1");
   begin
      UM.Save;
      raise Program_Error with "missing unit meter installation accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UM.Set_Installed_At (Start_Date);
   UM.Set_Number (" ");
   begin
      UM.Save;
      raise Program_Error with "blank unit meter number accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UM.Set_Number ("U-1");
   UM.Set_Removed_At (Earlier_Date);
   begin
      UM.Save;
      raise Program_Error with "unit meter removal before installation accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UM.Set_Removed_At (No_Time);
   UM.Save;
   Check (BM.Get_Id = UM.Get_Id, "separate meter tables start at the same ID");

   declare
      Other : Building_Meter_Type;
   begin
      Other.Open (UM.Get_Id);
      Check (Other.Get_Id = BM.Get_Id and Other.Get_Number = BM.Get_Number,
             "Numeric ID is scoped to the object table");
   end;

   BR.Create (BM);
   BR.Set_Date (Reading_Date);
   BR.Set_Value (-1.0);
   begin
      BR.Save;
      raise Program_Error with "negative reading accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Set_Value (0.0);
   BR.Set_Date (No_Time);
   begin
      BR.Save;
      raise Program_Error with "missing building reading date accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Set_Date (Earlier_Date);
   begin
      BR.Save;
      raise Program_Error with "building reading before installation accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Set_Date (Start_Date);
   BR.Save;
   BR.Set_Date (Reading_Date);
   BR.Save;
   UR.Create (UM);
   UR.Set_Date (Start_Date);
   UR.Set_Value (-1.0);
   begin
      UR.Save;
      raise Program_Error with "negative unit reading accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UR.Set_Value (12.3456);
   UR.Set_Date (Earlier_Date);
   begin
      UR.Save;
      raise Program_Error with "unit reading before installation accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UR.Set_Date (Start_Date);
   UR.Save;
   UR.Set_Date (Reading_Date);
   UR.Save;

   Duplicate.Create (BM);
   Duplicate.Set_Date (Reading_Date);
   Duplicate.Set_Value (4.0);
   begin
      Duplicate.Save;
      raise Program_Error with "duplicate reading accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Set_Value (23.4567);
   BR.Save;
   BRs.Load (BM);
   Check (BRs.Count = 1 and then BRs.First_Element.Value = 23.4567,
          "building reading update");
   URs.Load (UM);
   Check (URs.Count = 1 and then URs.First_Element.Value = 12.3456,
          "unit reading exact value");

   BMs.Load (Building);
   UMs.Load (Unit);
   Check (BMs.Count = 1 and UMs.Count = 1, "typed meter filters");
   Check (To_String (BMs.First_Element.Number) = "B-1", "record fields");
   BRs.Load (BMs.First_Element);
   URs.Load (UMs.First_Element);
   for R of BRs loop
      Check (R.Building_Meter_Id = BM.Get_Id, "building reading foreign key");
   end loop;
   for R of URs loop
      Check (R.Unit_Meter_Id = UM.Get_Id, "unit reading foreign key");
   end loop;

   BM.Set_Removed_At (Start_Date);
   begin
      BM.Save;
      raise Program_Error with "removal excluded existing readings";
   exception
      when IMO.Data_Error => null;
   end;
   BM.Set_Removed_At (Reading_Date);
   BM.Save;
   UM.Set_Removed_At (Start_Date);
   begin
      UM.Save;
      raise Program_Error with "unit meter removal excluded existing readings";
   exception
      when IMO.Data_Error => null;
   end;
   UM.Set_Removed_At (Reading_Date);
   UM.Save;
   BR.Set_Date (Later_Date);
   begin
      BR.Save;
      raise Program_Error with "building reading after removal accepted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Set_Date (Reading_Date);
   BR.Save;
   UR.Set_Date (Later_Date);
   begin
      UR.Save;
      raise Program_Error with "unit reading after removal accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UR.Set_Date (Reading_Date);
   UR.Save;
   UR.Set_Date (No_Time);
   begin
      UR.Save;
      raise Program_Error with "missing reading date accepted";
   exception
      when IMO.Data_Error => null;
   end;
   UR.Set_Date (Reading_Date);
   begin
      BM.Delete;
      raise Program_Error with "building meter with readings deleted";
   exception
      when IMO.Data_Error => null;
   end;
   begin
      UM.Delete;
      raise Program_Error with "unit meter with readings deleted";
   exception
      when IMO.Data_Error => null;
   end;
   begin
      Unit.Delete;
      raise Program_Error with "unit with meter deleted";
   exception
      when IMO.Data_Error => null;
   end;
   begin
      Kind.Delete;
      raise Program_Error with "used metertype deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Kind.Set_Unit ("kWh");
   begin
      Kind.Save;
      raise Program_Error with "used measurement unit changed";
   exception
      when IMO.Data_Error => null;
   end;
   Kinds.Load;
   Check (To_String (Kinds.First_Element.Unit) = "m3", "failed change persisted");

   UR.Delete;
   UM.Delete;
   Unit.Delete;
   begin
      Building.Delete;
      raise Program_Error with "building with meter deleted";
   exception
      when IMO.Data_Error => null;
   end;
   BR.Delete;
   BM.Delete;
   Building.Delete;
   Property.Delete;
   Kind.Delete;

   BMs.Load;
   UMs.Load;
   BRs.Load;
   URs.Load;
   Check (BMs.Is_Empty and UMs.Is_Empty and BRs.Is_Empty and URs.Is_Empty,
          "meter deletion");
   Check (Kinds.Count = 1, "detached snapshot changed by deletion");
   IMO.Application.Shutdown;
   IMO.Application.Initialize;
   Check (Kinds.Count = 1, "snapshot lost after initialize");
   Kinds.Load;
   Check (Kinds.Is_Empty, "types reset");
   begin
      Duplicate.Save;
      raise Program_Error with "stale reading handle accepted";
   exception
      when IMO.State_Error => null;
   end;
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_meters");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Meters;
