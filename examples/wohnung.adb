with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Wohnung is

   Haus         : Haus_Type;
   Wohnung_List : Wohnung_List_Type;

begin
   IMO.Application.Initialize;

   Haus.Create;
   Haus.Set_Name ("Musterhaus");
   Haus.Set_Strasse ("Hauptstrasse 12");
   Haus.Set_Ort ("Freiburg");
   Haus.Save;

   declare
      Item : Wohnung_Type;
   begin
      Item.Create (Haus);
      Item.Set_Name ("Wohnung 1");
      Item.Set_Flaeche (85.50);
      Item.Save;
   end;

   declare
      Item : Wohnung_Type;
   begin
      Item.Create (Haus);
      Item.Set_Name ("Wohnung 2");
      Item.Set_Flaeche (62.00);
      Item.Save;
   end;

   Put_Line (Haus.Get_Name);
   Wohnung_List.Load (Haus);

   for Wohnung of Wohnung_List loop
      Put_Line (Wohnung.Get_Name);
      Put_Line (Flaeche_Type'Image (Wohnung.Get_Flaeche) & " m2");
   end loop;

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Wohnung;
