with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;

procedure Building is

   Root_Property : Property_Type;

   Building_List : Building_List_Type;

begin
   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;

   declare
      Item : Building_Type;
   begin
      Item.Create (Root_Property);
      Item.Set_Name ("Musterhaus");
      Item.Set_Street ("Hauptstrasse 12");
      Item.Set_Postal_Code ("79098");
      Item.Set_City ("Freiburg");
      Item.Save;
   end;

   declare
      Item : Building_Type;
   begin
      Item.Create (Root_Property);
      Item.Set_Name ("Gartenhaus");
      Item.Set_Street ("Gartenweg 3");
      Item.Set_Postal_Code ("79199");
      Item.Set_City ("Kirchzarten");
      Item.Save;
   end;

   Building_List.Load;

   for Building of Building_List loop
      Put_Line (To_String (Building.Name));
      Put_Line (To_String (Building.Street));
      Put_Line (To_String (Building.Postal_Code) & " " & To_String (Building.City));
      New_Line;
   end loop;

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Building;
