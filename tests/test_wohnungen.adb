with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen;
with IMO.Model.Wohnungen;

procedure Test_Wohnungen is
   package W renames IMO.Wohnungen;

   Haus_A, Haus_B : Haus_Type;
   Haus_List : Haus_List_Type;
   Item, Other, Pending : W.Wohnung_Type;
   List : W.Wohnung_List_Type;
   Snapshot : W.Wohnung_Record_Type;
   Id : Id_Type;
   N : Natural := 0;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;
   Check (List.Is_Empty, "empty list");

   Haus_A.Create;
   Haus_A.Set_Name ("Haus A");
   begin
      Item.Create (Haus_A);
      raise Program_Error with "Unsaved Haus accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Haus_A.Save;

   Haus_B.Create;
   Haus_B.Set_Name ("Haus B");
   Haus_B.Save;

   Item.Create (Haus_A);
   Check (Item.Get_Id = No_Id, "new Wohnung");
   Check (Item.Get_Haus_Id = Haus_A.Get_Id, "parent association");

   List.Load;
   Check (List.Is_Empty, "Create does not insert");

   Item.Set_Name ("Wohnung A");
   begin
      Item.Save;
      raise Program_Error with "Zero area accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Item.Set_Flaeche (85.50);
   Item.Save;
   Id := Item.Get_Id;

   List.Load;
   Check (List.Count = 1, "all Wohnungen before second Wohnung");
   declare
      Unsaved_Haus : Haus_Record_Type;
   begin
      begin
         List.Load (Unsaved_Haus);
         raise Program_Error with "No_Id record filter accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Check (List.Count = 1, "invalid filter preserves snapshot");
   end;
   List.Load (Haus_B);
   Check (List.Is_Empty, "Haus without Wohnungen returns empty list");

   Other.Create (Haus_B);
   Other.Set_Name ("Wohnung B");
   Other.Set_Flaeche (62.00);
   Other.Save;

   List.Load;
   Check (List.Count = 2, "all Wohnungen");
   List.Load (Haus_A);
   Check (List.Count = 1, "filtered by Haus A");

   for Wohnung of List loop
      N := N + 1;
      Check (Wohnung.Get_Id = Id, "filtered identity");
      Check (Wohnung.Get_Name = "Wohnung A", "filtered name");
      Check (Wohnung.Get_Haus_Id = Haus_A.Get_Id, "parent identity");
      Check (Wohnung.Get_Flaeche = 85.50, "exact area");
      Snapshot := Wohnung;
   end loop;
   Check (N = 1, "native iteration");

   declare
      Model_Record : constant IMO.Model.Wohnungen.Wohnung_Record_Type := Snapshot;
      Public_Record : constant W.Wohnung_Record_Type := Model_Record;
      Model_List : constant IMO.Model.Wohnungen.Wohnung_Vectors.Vector :=
        W.Wohnung_Vectors.Vector (List);
   begin
      Check (W.Get_Name (Public_Record) = "Wohnung A", "public record getter");
      Check (W."=" (Public_Record, Snapshot), "public record equality");
      Check (Model_List.First_Element.Get_Haus_Id = Haus_A.Get_Id,
             "shared Wohnung vector type");
   end;

   declare
      use W;
      Copy : Wohnung_Record_Type := Snapshot;
   begin
      Check (Copy = Snapshot, "identical Wohnung records");

      Copy.Name := To_Unbounded_String ("Other name");
      Check (Copy.Get_Id = Snapshot.Get_Id, "same Wohnung identity");
      Check (not (Copy = Snapshot), "different Wohnung name");

      Copy := Snapshot;
      Copy.Flaeche := 90.25;
      Check (not (Copy = Snapshot), "different Wohnung area");

      Copy := Snapshot;
      Copy.Haus_Id := Haus_B.Get_Id;
      Check (not (Copy = Snapshot), "different Wohnung parent");

      Copy := Snapshot;
      Copy.Id := Other.Get_Id;
      Check (not (Copy = Snapshot), "different Wohnung identity");

      Copy := Snapshot;
      Check (Copy = Snapshot, "restored Wohnung record equality");
   end;

   Haus_List.Load;
   for Haus of Haus_List loop
      List.Load (Haus);
      Check (List.Count = 1, "filter via detached Haus record");
      for Wohnung of List loop
         Check (Wohnung.Get_Haus_Id = Haus.Get_Id, "record filter identity");
      end loop;
   end loop;

   declare
      Edited : W.Wohnung_Type;
   begin
      Edited.Open (Id);
      Edited.Set_Flaeche (90.25);
      Edited.Save;
   end;

   List.Load (Haus_A);
   for Wohnung of List loop
      Check (Wohnung.Get_Flaeche = 90.25, "update saved");
      Check (Wohnung.Get_Id = Snapshot.Get_Id, "updated Wohnung retains identity");
      Check (not W."=" (Wohnung, Snapshot), "updated Wohnung differs from old snapshot");
   end loop;
   Check (Snapshot.Get_Flaeche = 85.50, "detached snapshot unchanged");

   List.Clear;
   Check (List.Is_Empty, "clear list");
   List.Load (Haus_A);
   Check (List.Count = 1, "clear does not delete");

   begin
      Haus_A.Delete;
      raise Program_Error with "Haus with Wohnung deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Check (Haus_A.Get_Name = "Haus A", "failed deletion preserves handle");

   Pending.Create (Haus_A);
   Pending.Set_Name ("Pending");
   Pending.Set_Flaeche (50.0);

   Item.Delete;
   Haus_A.Delete;

   begin
      Pending.Save;
      raise Program_Error with "Orphan Wohnung saved";
   exception
      when IMO.Not_Found => null;
   end;

   List.Load;
   Check (List.Count = 1, "only Haus B Wohnung remains");

   begin
      List.Load (Haus_A);
      raise Program_Error with "Unbound Haus filter accepted";
   exception
      when IMO.State_Error => null;
   end;
   Check (List.Count = 1, "failed Load leaves prior snapshot intact");

   IMO.Application.Shutdown;
   Check (List.Count = 1, "detached list survives Shutdown");
   for Wohnung of List loop
      Check (Wohnung.Get_Name = "Wohnung B", "detached list content after Shutdown");
   end loop;
   Check (Snapshot.Get_Name = "Wohnung A", "record survives Shutdown");
   IMO.Application.Initialize;

   begin
      Other.Save;
      raise Program_Error with "Stale Wohnung accepted";
   exception
      when IMO.State_Error => null;
   end;

   List.Load;
   Check (List.Is_Empty, "new Memory session");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_wohnungen");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Wohnungen;
