with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Test_List_API is
   Haus, Other : Haus_Type;
   Haeuser, Haus_Copy : Haus_List_Type;
   Wohnungen, Wohnung_Copy : Wohnung_List_Type;
   Haus_Snapshot : Haus_Record_Type;
   Wohnung_Snapshot : Wohnung_Record_Type;
   Areas : constant array (1 .. 3) of IMO.Types.Flaeche_Type :=
     (30.50, 61.00, 91.50);
   Area_Sum : IMO.Types.Flaeche_Type := 0.0;
   N : Natural := 0;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   Check (Haeuser.Count = 0 and Haeuser.Is_Empty, "new Haus list");
   Check (Wohnungen.Count = 0 and Wohnungen.Is_Empty, "new Wohnung list");
   IMO.Application.Initialize;

   Haus.Create;
   Haus.Set_Name ("Haus A");
   Haus.Save;
   Other.Create;
   Other.Set_Name ("Haus B");
   Other.Save;

   for I in Areas'Range loop
      declare
         Wohnung : Wohnung_Type;
      begin
         if I <= 2 then
            Wohnung.Create (Haus);
         else
            Wohnung.Create (Other);
         end if;
         Wohnung.Set_Name ("Wohnung" & Integer'Image (I));
         Wohnung.Set_Flaeche (Areas (I));
         Wohnung.Save;
      end;
   end loop;

   Haeuser.Load;
   Haeuser.Load;
   Check (Haeuser.Count = 2, "Haus reload replaces rather than appends");
   Haus_Copy := Haeuser;
   Haus_Snapshot := Haeuser.First_Element;
   Haus_Snapshot.Name := To_Unbounded_String ("Local Haus");
   Haeuser.Replace_Element (Haeuser.First_Index, Haus_Snapshot);
   Check (Haus_Copy.First_Element.Get_Name /= "Local Haus", "independent Haus list copy");
   Haeuser.Clear;
   Check (Haus_Copy.Count = 2 and Haeuser.Is_Empty, "local Haus Clear");
   Haeuser.Load;
   Check (Haeuser.Count = 2, "local edits do not delete stored houses");

   Wohnungen.Load;
   Check (Wohnungen.Count = 3, "all Wohnungen");
   Wohnung_Copy := Wohnungen;
   Wohnungen.Load (Haus);
   Wohnungen.Load (Haus);
   Check (Wohnungen.Count = 2 and Wohnung_Copy.Count = 3,
          "filtered reload replaces contents without changing copy");

   for Wohnung of Wohnungen loop
      Check (Wohnung.Get_Haus_Id = Haus.Get_Id, "filtered parent");
      Area_Sum := Area_Sum + Wohnung.Get_Flaeche;
      N := N + 1;
   end loop;
   Check (N = 2 and Area_Sum = 91.50, "native iteration and area sum");
   Wohnung_Snapshot := Wohnungen.First_Element;
   Wohnung_Snapshot.Flaeche := 99.00;
   Wohnungen.Replace_Element (Wohnungen.First_Index, Wohnung_Snapshot);
   Wohnungen.Append (Wohnung_Snapshot);
   Check (Wohnungen.Count = 3 and Wohnung_Copy.Count = 3, "local vector append");
   Wohnungen.Load (Haus);
   Check (Wohnungen.Count = 2, "local append not persisted");
   for Wohnung of Wohnungen loop
      Check (Wohnung.Get_Flaeche /= 99.00, "local area edit not persisted");
   end loop;

   Wohnungen.Load (Other);
   Check (Wohnungen.Count = 1, "filter switch replaces prior subset");
   Check (Wohnungen.First_Element.Get_Haus_Id = Other.Get_Id, "second parent");
   Wohnungen.Load;
   Check (Wohnungen.Count = 3, "unfiltered reload restores full list");
   Wohnungen.Clear;
   Check (Wohnung_Copy.Count = 3 and Wohnungen.Is_Empty, "local Wohnung Clear");
   Wohnungen.Load;
   Check (Wohnungen.Count = 3, "Clear does not delete Wohnungen");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_list_api");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_List_API;
