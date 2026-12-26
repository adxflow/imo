with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Unit is

   Root_Property : Property_Type;

   Building      : Building_Type;
   Unit_List     : Unit_List_Type;

begin
   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;

   Building.Create (Root_Property);
   Building.Set_Name ("Musterhaus");
   Building.Set_Street ("Hauptstrasse 12");
   Building.Set_City ("Freiburg");
   Building.Save;

   declare
      Item : Unit_Type;
   begin
      Item.Create (Building);
      Item.Set_Name ("Unit 1");
      Item.Set_Area (85.50);
      Item.Set_Floor (2);
      Item.Save;
   end;

   declare
      Item : Unit_Type;
   begin
      Item.Create (Building);
      Item.Set_Name ("Unit 2");
      Item.Set_Area (62.00);
      Item.Set_Floor (0);
      Item.Save;
   end;

   Put_Line (Building.Get_Name);
   Unit_List.Load (Building);

   for Unit of Unit_List loop
      Put_Line (To_String (Unit.Name));
      Put_Line (Area_Type'Image (Unit.Area) & " m2");
      Put_Line ("Floor:" & Integer'Image (Unit.Floor));
   end loop;

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Unit;
