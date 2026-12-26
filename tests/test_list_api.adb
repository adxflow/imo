with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Test_List_API is

   Root_Property : Property_Type;
   Building, Other : Building_Type;
   Buildings, Building_Copy : Building_List_Type;
   Units, Unit_Copy : Unit_List_Type;
   Building_Snapshot : Building_Record_Type;
   Unit_Snapshot : Unit_Record_Type;
   Areas : constant array (1 .. 3) of IMO.Types.Area_Type :=
     (30.50, 61.00, 91.50);
   Area_Sum : IMO.Types.Area_Type := 0.0;
   N : Natural := 0;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   Check (Buildings.Count = 0 and Buildings.Is_Empty, "new Building list");
   Check (Units.Count = 0 and Units.Is_Empty, "new Unit list");
   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;

   Building.Create (Root_Property);
   Building.Set_Name ("Building A");
   Building.Save;
   Other.Create (Root_Property);
   Other.Set_Name ("Building B");
   Other.Save;

   for I in Areas'Range loop
      declare
         Unit : Unit_Type;
      begin
         if I <= 2 then
            Unit.Create (Building);
         else
            Unit.Create (Other);
         end if;
         Unit.Set_Name ("Unit" & Integer'Image (I));
         Unit.Set_Area (Areas (I));
         Unit.Save;
      end;
   end loop;

   Buildings.Load;
   Buildings.Load;
   Check (Buildings.Count = 2, "Building reload replaces rather than appends");
   Building_Copy := Buildings;
   Building_Snapshot := Buildings.First_Element;
   Building_Snapshot.Name := To_Unbounded_String ("Local Building");
   Buildings.Replace_Element (Buildings.First_Index, Building_Snapshot);
   Check (Building_Copy.First_Element.Get_Name /= "Local Building", "independent Building list copy");
   Buildings.Clear;
   Check (Building_Copy.Count = 2 and Buildings.Is_Empty, "local Building Clear");
   Buildings.Load;
   Check (Buildings.Count = 2, "local edits do not delete stored houses");

   Units.Load;
   Check (Units.Count = 3, "all Units");
   Unit_Copy := Units;
   Units.Load (Building);
   Units.Load (Building);
   Check (Units.Count = 2 and Unit_Copy.Count = 3,
          "filtered reload replaces contents without changing copy");

   for Unit of Units loop
      Check (Unit.Get_Building_Id = Building.Get_Id, "filtered parent");
      Area_Sum := Area_Sum + Unit.Get_Area;
      N := N + 1;
   end loop;
   Check (N = 2 and Area_Sum = 91.50, "native iteration and area sum");
   Unit_Snapshot := Units.First_Element;
   Unit_Snapshot.Area := 99.00;
   Units.Replace_Element (Units.First_Index, Unit_Snapshot);
   Units.Append (Unit_Snapshot);
   Check (Units.Count = 3 and Unit_Copy.Count = 3, "local vector append");
   Units.Load (Building);
   Check (Units.Count = 2, "local append not persisted");
   for Unit of Units loop
      Check (Unit.Get_Area /= 99.00, "local area edit not persisted");
   end loop;

   Units.Load (Other);
   Check (Units.Count = 1, "filter switch replaces prior subset");
   Check (Units.First_Element.Get_Building_Id = Other.Get_Id, "second parent");
   Units.Load;
   Check (Units.Count = 3, "unfiltered reload restores full list");
   Units.Clear;
   Check (Unit_Copy.Count = 3 and Units.Is_Empty, "local Unit Clear");
   Units.Load;
   Check (Units.Count = 3, "Clear does not delete Units");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_list_api");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_List_API;
