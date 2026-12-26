with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Haeuser; use IMO.Haeuser;

procedure Haus is

   Haus_List : Haus_List_Type;

begin
   IMO.Application.Initialize;

   declare
      Item : Haus_Type;
   begin
      Item.Create;
      Item.Set_Name ("Musterhaus");
      Item.Set_Strasse ("Hauptstrasse 12");
      Item.Set_PLZ ("79098");
      Item.Set_Ort ("Freiburg");
      Item.Save;
   end;

   declare
      Item : Haus_Type;
   begin
      Item.Create;
      Item.Set_Name ("Gartenhaus");
      Item.Set_Strasse ("Gartenweg 3");
      Item.Set_PLZ ("79199");
      Item.Set_Ort ("Kirchzarten");
      Item.Save;
   end;

   Haus_List.Load;

   for Haus of Haus_List loop
      Put_Line (Haus.Get_Name);
      Put_Line (Haus.Get_Strasse);
      Put_Line (Haus.Get_PLZ & " " & Haus.Get_Ort);
      New_Line;
   end loop;

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Haus;
