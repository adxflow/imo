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
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;

procedure Test_Temporary_Database is
   type Entity_Set is limited record
      Property : Property_Type;
      Building : Building_Type;
      Unit     : Unit_Type;
      Kind     : Metertype_Type;
      BM       : Building_Meter_Type;
      BR       : Building_Meter_Reading_Type;
      UM       : Unit_Meter_Type;
      UR       : Unit_Meter_Reading_Type;
   end record;

   type Identity_Set is array (Positive range 1 .. 8) of Id_Type;

   First, Second, Reloaded, Fresh : Entity_Set;
   First_Ids, Second_Ids, Fresh_Ids : Identity_Set;
   Snapshot : Property_List_Type;
   Installed : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-01-01 00:00:00", Time_Zone => 0));
   Reading_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-02-01 00:00:00", Time_Zone => 0));

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   function Ids (Items : Entity_Set) return Identity_Set is
   begin
      return (Items.Property.Get_Id, Items.Building.Get_Id, Items.Unit.Get_Id,
              Items.Kind.Get_Id, Items.BM.Get_Id, Items.BR.Get_Id,
              Items.UM.Get_Id, Items.UR.Get_Id);
   end Ids;

   procedure Check_Sequence (Keys : Identity_Set; Previous : Id_Type) is
      Last : Id_Type := Previous;
   begin
      for Id of Keys loop
         Check (Id = Last + 1, "Global temporary SQLite identity sequence");
         Last := Id;
      end loop;
   end Check_Sequence;

   procedure Create_Set (Items : in out Entity_Set; Name : String) is
   begin
      Items.Property.Create;
      Items.Property.Set_Name (Name);
      Items.Property.Save;
      Items.Building.Create (Items.Property);
      Items.Building.Set_Name (Name);
      Items.Building.Save;
      Items.Unit.Create (Items.Building);
      Items.Unit.Set_Name (Name);
      Items.Unit.Set_Area (40.00);
      Items.Unit.Save;
      Items.Kind.Create;
      Items.Kind.Set_Name (Name);
      Items.Kind.Set_Unit ("m3");
      Items.Kind.Save;
      Items.BM.Create (Items.Building, Items.Kind);
      Items.BM.Set_Number (Name & "-B");
      Items.BM.Set_Installed_At (Installed);
      Items.BM.Save;
      Items.BR.Create (Items.BM);
      Items.BR.Set_Date (Reading_Date);
      Items.BR.Set_Value (1.0);
      Items.BR.Save;
      Items.UM.Create (Items.Unit, Items.Kind);
      Items.UM.Set_Number (Name & "-U");
      Items.UM.Set_Installed_At (Installed);
      Items.UM.Save;
      Items.UR.Create (Items.UM);
      Items.UR.Set_Date (Reading_Date);
      Items.UR.Set_Value (1.0);
      Items.UR.Save;
   end Create_Set;

   procedure Update_Set (Items : in out Entity_Set) is
   begin
      Items.Property.Set_Name ("Updated");
      Items.Property.Save;
      Items.Building.Set_Street ("Updated street");
      Items.Building.Save;
      Items.Unit.Set_Area (55.25);
      Items.Unit.Save;
      Items.Kind.Set_Name ("Updated type");
      Items.Kind.Save;
      Items.BM.Set_Info ("Updated building meter");
      Items.BM.Save;
      Items.BR.Set_Value (12.3456);
      Items.BR.Save;
      Items.UM.Set_Info ("Updated unit meter");
      Items.UM.Save;
      Items.UR.Set_Value (23.4567);
      Items.UR.Save;
   end Update_Set;

   procedure Open_Set (Items : in out Entity_Set; Keys : Identity_Set) is
   begin
      Items.Property.Open (Keys (1));
      Items.Building.Open (Keys (2));
      Items.Unit.Open (Keys (3));
      Items.Kind.Open (Keys (4));
      Items.BM.Open (Keys (5));
      Items.BR.Open (Keys (6));
      Items.UM.Open (Keys (7));
      Items.UR.Open (Keys (8));
   end Open_Set;

   procedure Delete_Set (Items : in out Entity_Set) is
   begin
      Items.UR.Delete;
      Items.UM.Delete;
      Items.BR.Delete;
      Items.BM.Delete;
      Items.Unit.Delete;
      Items.Building.Delete;
      Items.Property.Delete;
      Items.Kind.Delete;
   end Delete_Set;

   procedure Check_Lists (Expected : Natural) is
      Properties : Property_List_Type;
      Buildings : Building_List_Type;
      Units : Unit_List_Type;
      Kinds : Metertype_List_Type;
      BMs : Building_Meter_List_Type;
      BRs : Building_Meter_Reading_List_Type;
      UMs : Unit_Meter_List_Type;
      URs : Unit_Meter_Reading_List_Type;
   begin
      Properties.Load;
      Buildings.Load;
      Units.Load;
      Kinds.Load;
      BMs.Load;
      BRs.Load;
      UMs.Load;
      URs.Load;
      Check (Properties.Count = Expected and Buildings.Count = Expected
             and Units.Count = Expected and Kinds.Count = Expected
             and BMs.Count = Expected and BRs.Count = Expected
             and UMs.Count = Expected and URs.Count = Expected,
             "Unexpected list count");
   end Check_Lists;

begin
   IMO.Application.Initialize;
   Check_Lists (0);
   Create_Set (First, "First");
   First_Ids := Ids (First);
   Check_Sequence (First_Ids, No_Id);
   Create_Set (Second, "Second");
   Second_Ids := Ids (Second);
   Check_Sequence (Second_Ids, First_Ids (8));
   Check_Lists (2);
   Snapshot.Load;

   -- Update the second record in each table. Do not assign new IDs,
   -- append duplicates, change the first records or mutate detached snapshots.
   Update_Set (Second);
   Check (Ids (Second) = Second_Ids, "Update changed identities");
   Check_Lists (2);
   Check (Snapshot.Count = 2 and then
          To_String (Snapshot.Last_Element.Name) = "Second",
          "Update changed a detached snapshot");

   declare
      Untouched : Entity_Set;
   begin
      Open_Set (Untouched, First_Ids);
      Check (Untouched.Property.Get_Name = "First"
             and Untouched.Building.Get_Street = ""
             and Untouched.Unit.Get_Area = 40.00
             and Untouched.Kind.Get_Name = "First"
             and Untouched.BM.Get_Info = ""
             and Untouched.BR.Get_Value = 1.0
             and Untouched.UM.Get_Info = ""
             and Untouched.UR.Get_Value = 1.0,
             "Update modified the wrong record");
   end;

   -- Remove the first record in every table; all remaining identities must
   -- still resolve independently of the shifted vector positions.
   Delete_Set (First);
   Check_Lists (1);
   Open_Set (Reloaded, Second_Ids);
   Check (Ids (Reloaded) = Second_Ids
          and Reloaded.Property.Get_Name = "Updated"
          and Reloaded.Building.Get_Street = "Updated street"
          and Reloaded.Unit.Get_Area = 55.25
          and Reloaded.Kind.Get_Name = "Updated type"
          and Reloaded.BM.Get_Info = "Updated building meter"
          and Reloaded.BR.Get_Value = 12.3456
          and Reloaded.UM.Get_Info = "Updated unit meter"
          and Reloaded.UR.Get_Value = 23.4567,
          "Updated record could not be reopened");

   begin
      First.Property.Open (First_Ids (1));
      raise Program_Error with "Deleted record still exists";
   exception
      when IMO.Not_Found => null;
   end;
   Delete_Set (Reloaded);
   Check_Lists (0);
   begin
      Second.Property.Save;
      raise Program_Error with "Update recreated a deleted record";
   exception
      when IMO.Not_Found => null;
   end;

   -- A deleted identity is never reused, including across temporary sessions.
   Create_Set (First, "Before reset");
   Fresh_Ids := Ids (First);
   Check_Sequence (Fresh_Ids, Second_Ids (8));
   Check_Lists (1);
   IMO.Application.Shutdown;
   IMO.Application.Initialize;
   Check_Lists (0);
   Create_Set (Fresh, "After reset");
   Check_Sequence (Ids (Fresh), Fresh_Ids (8));
   Check_Lists (1);
   Check (Snapshot.Count = 2, "Reinitialize changed a detached snapshot");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_temporary_database");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Temporary_Database;
