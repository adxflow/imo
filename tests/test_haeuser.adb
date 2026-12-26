with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Model.Haeuser;
with IMO.Model.Types;

procedure Test_Haeuser is
   use type Haus_Id_Type;
   Item, Other, Stale : Haus_Type;
   List : Haus_List_Type;
   Snapshot : Haus_Record_Type;
   Id : IMO.Types.Id_Type;
   N : Natural := 0;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   Check (not IMO.Application.Is_Initialized, "initial state");
   Check (List.Is_Empty, "empty list");

   begin
      Item.Create;
      raise Program_Error with "Create before Initialize accepted";
   exception
      when IMO.State_Error => null;
   end;

   IMO.Application.Initialize;

   begin
      IMO.Application.Initialize;
      raise Program_Error with "Duplicate Initialize accepted";
   exception
      when IMO.State_Error => null;
   end;

   Item.Create;
   Check (Item.Get_Id = IMO.Types.No_Id, "new object has no identity");
   List.Load;
   Check (List.Is_Empty, "Create must not insert");

   begin
      Item.Save;
      raise Program_Error with "Empty name accepted";
   exception
      when IMO.Data_Error => null;
   end;

   Item.Set_Name ("Haus A");
   Item.Set_Strasse ("Testweg 1");
   Item.Save;
   Id := Item.Get_Id;
   Check (Id /= IMO.Types.No_Id, "identity assigned");

   List.Load;
   Check (List.Count = 1, "one saved Haus");
   for Haus of List loop
      N := N + 1;
      Check (Haus.Get_Id = Id, "list identity");
      Check (Haus.Get_Name = "Haus A", "list name");
      Snapshot := Haus;
   end loop;
   Check (N = 1, "iteration count");

   declare
      Model_Id : constant IMO.Model.Types.Id_Type := Id;
      Model_Record : constant IMO.Model.Haeuser.Haus_Record_Type := Snapshot;
      Public_Record : constant Haus_Record_Type := Model_Record;
      Model_List : constant IMO.Model.Haeuser.Haus_Vectors.Vector :=
        Haus_Vectors.Vector (List);
   begin
      Check (Model_Record.Get_Id = Model_Id, "shared identity type");
      Check (Get_Name (Public_Record) = "Haus A", "public record getter");
      Check (Public_Record = Snapshot, "public record equality");
      Check (Model_List.First_Element.Get_Id = Id, "shared vector type");
   end;

   declare
      Copy : Haus_Record_Type := Snapshot;
   begin
      Check (Copy = Snapshot, "identical Haus records");

      Copy.Name := To_Unbounded_String ("Other name");
      Check (Copy.Get_Id = Snapshot.Get_Id, "same Haus identity");
      Check (not (Copy = Snapshot), "different Haus name");

      Copy := Snapshot;
      Copy.Strasse := To_Unbounded_String ("Other street");
      Check (not (Copy = Snapshot), "different Haus street");

      Copy := Snapshot;
      Copy.PLZ := To_Unbounded_String ("79199");
      Check (not (Copy = Snapshot), "different Haus postal code");

      Copy := Snapshot;
      Copy.Ort := To_Unbounded_String ("Kirchzarten");
      Check (not (Copy = Snapshot), "different Haus city");

      Copy := Snapshot;
      Copy.Id := Id + 1;
      Check (not (Copy = Snapshot), "different Haus identity");

      Copy := Snapshot;
      Check (Copy = Snapshot, "restored Haus record equality");
   end;

   Other.Open (Id);
   Other.Set_Name ("Haus B");
   Other.Save;

   for Haus of List loop
      Check (Haus.Get_Name = "Haus A", "snapshot unchanged");
   end loop;

   List.Load;
   for Haus of List loop
      Check (Haus.Get_Name = "Haus B", "updated snapshot");
      Check (Haus.Get_Id = Snapshot.Get_Id, "updated Haus retains identity");
      Check (not (Haus = Snapshot), "updated Haus differs from old snapshot");
   end loop;

   List.Clear;
   Check (List.Is_Empty and List.Count = 0, "Clear list");
   Check (Snapshot.Get_Name = "Haus A", "record survives Clear and Load");
   List.Append (Snapshot);
   Check (List.Count = 1, "standard vector operation");
   List.Clear;
   List.Load;
   Check (List.Count = 1, "local list changes did not change storage");
   for Haus of List loop
      Check (Haus.Get_Name = "Haus B", "local append did not overwrite saved house");
   end loop;

   Other.Delete;
   List.Load;
   Check (List.Is_Empty, "explicit Delete");
   begin
      Other.Open (Id);
      raise Program_Error with "Deleted entity still available";
   exception
      when IMO.Not_Found => null;
   end;

   Stale.Create;
   Stale.Set_Name ("Stale");
   Stale.Save;
   List.Load;
   IMO.Application.Shutdown;
   Check (Snapshot.Get_Id = Id and Snapshot.Get_Name = "Haus A",
          "record survives Shutdown");
   IMO.Application.Initialize;
   Check (Snapshot.Get_Strasse = "Testweg 1", "record survives new session");

   begin
      Stale.Save;
      raise Program_Error with "Stale entity accepted";
   exception
      when IMO.State_Error => null;
   end;

   Check (List.Count = 1, "detached list survives new session");
   for Haus of List loop
      Check (Haus.Get_Name = "Stale", "detached list content");
   end loop;

   List.Load;
   Check (List.Is_Empty, "new Memory session");
   IMO.Application.Shutdown;
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_haeuser");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Haeuser;
