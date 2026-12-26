with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Property is
   Estate : Property_Type;
   Building : Building_Type;
   Unit : Unit_Type;
   Property_List : Property_List_Type;
   Building_List : Building_List_Type;
   Unit_List : Unit_List_Type;
begin
   IMO.Application.Initialize;

   Estate.Create;
   Estate.Set_Name ("Sonnenhof");
   Estate.Save;

   Building.Create (Estate);
   Building.Set_Name ("Building A");
   Building.Set_Street ("Hauptstrasse 12");
   Building.Set_Postal_Code ("79098");
   Building.Set_City ("Freiburg");
   Building.Save;

   Unit.Create (Building);
   Unit.Set_Name ("Unit 1");
   Unit.Set_Area (85.50);
   Unit.Save;

   Property_List.Load;
   for P of Property_List loop
      Put_Line (To_String (P.Name));
      Building_List.Load (P);
      for B of Building_List loop
         Put_Line ("  " & To_String (B.Name));
         Unit_List.Load (B);
         for U of Unit_List loop
            Put_Line ("    " & To_String (U.Name) & " " & Area_Type'Image (U.Area) & " m2");
         end loop;
      end loop;
   end loop;

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Property;
