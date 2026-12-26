with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Model.Buildings;
with IMO.Model.Types;

procedure Test_Buildings is

   Root_Property : Property_Type;
   use type IMO.Types.Id_Type;
   Item, Other, Stale : Building_Type;
   List : Building_List_Type;
   Snapshot : Building_Record_Type;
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
      Item.Create (Root_Property);
      raise Program_Error with "Create before Initialize accepted";
   exception
      when IMO.State_Error => null;
   end;

   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;

   begin
      IMO.Application.Initialize;
      raise Program_Error with "Duplicate Initialize accepted";
   exception
      when IMO.State_Error => null;
   end;

   Item.Create (Root_Property);
   Check (Item.Get_Id = IMO.Types.No_Id, "new object has no identity");
   List.Load;
   Check (List.Is_Empty, "Create must not insert");

   begin
      Item.Save;
      raise Program_Error with "Empty name accepted";
   exception
      when IMO.Data_Error => null;
   end;

   Item.Set_Name ("Building A");
   Item.Set_Street ("Testweg 1");
   Item.Save;
   Id := Item.Get_Id;
   Check (Id /= IMO.Types.No_Id, "identity assigned");

   List.Load;
   Check (List.Count = 1, "one saved Building");
   for Building of List loop
      N := N + 1;
      Check (Building.Id = Id, "list identity");
      Check (To_String (Building.Name) = "Building A", "list name");
      Snapshot := Building;
   end loop;
   Check (N = 1, "iteration count");

   declare
      Model_Id : constant IMO.Model.Types.Id_Type := Id;
      Model_Record : constant IMO.Model.Buildings.Building_Record_Type := Snapshot;
      Public_Record : constant Building_Record_Type := Model_Record;
      Model_List : constant IMO.Model.Buildings.Building_Vectors.Vector :=
        Building_Vectors.Vector (List);
   begin
      Check (Model_Record.Id = Model_Id, "shared identity type");
      Check (To_String (Public_Record.Name) = "Building A", "public record name");
      Check (Public_Record = Snapshot, "public record equality");
      Check (Model_List.First_Element.Id = Id, "shared vector type");
   end;

   declare
      Copy : Building_Record_Type := Snapshot;
   begin
      Check (Copy = Snapshot, "identical Building records");

      Copy.Name := To_Unbounded_String ("Other name");
      Check (Copy.Id = Snapshot.Id, "same Building identity");
      Check (not (Copy = Snapshot), "different Building name");

      Copy := Snapshot;
      Copy.Street := To_Unbounded_String ("Other street");
      Check (not (Copy = Snapshot), "different Building street");

      Copy := Snapshot;
      Copy.Postal_Code := To_Unbounded_String ("79199");
      Check (not (Copy = Snapshot), "different Building postal code");

      Copy := Snapshot;
      Copy.City := To_Unbounded_String ("Kirchzarten");
      Check (not (Copy = Snapshot), "different Building city");

      Copy := Snapshot;
      Copy.Property_Id := IMO.Types.No_Id;
      Check (not (Copy = Snapshot), "different Building parent");

      Copy := Snapshot;
      Copy.Id := Id + 1;
      Check (not (Copy = Snapshot), "different Building identity");

      Copy := Snapshot;
      Check (Copy = Snapshot, "restored Building record equality");
   end;

   Other.Open (Id);
   Other.Set_Name ("Building B");
   Other.Save;

   for Building of List loop
      Check (To_String (Building.Name) = "Building A", "snapshot unchanged");
   end loop;

   List.Load;
   for Building of List loop
      Check (To_String (Building.Name) = "Building B", "updated snapshot");
      Check (Building.Id = Snapshot.Id, "updated Building retains identity");
      Check (not (Building = Snapshot), "updated Building differs from old snapshot");
   end loop;

   List.Clear;
   Check (List.Is_Empty and List.Count = 0, "Clear list");
   Check (To_String (Snapshot.Name) = "Building A", "record survives Clear and Load");
   List.Append (Snapshot);
   Check (List.Count = 1, "standard vector operation");
   List.Clear;
   List.Load;
   Check (List.Count = 1, "local list changes did not change storage");
   for Building of List loop
      Check (To_String (Building.Name) = "Building B", "local append did not overwrite saved house");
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

   Stale.Create (Root_Property);
   Stale.Set_Name ("Stale");
   Stale.Save;
   List.Load;
   IMO.Application.Shutdown;
   Check (Snapshot.Id = Id and To_String (Snapshot.Name) = "Building A",
          "record survives Shutdown");
   IMO.Application.Initialize;
   Check (To_String (Snapshot.Street) = "Testweg 1", "record survives new session");

   begin
      Stale.Save;
      raise Program_Error with "Stale entity accepted";
   exception
      when IMO.State_Error => null;
   end;

   Check (List.Count = 1, "detached list survives new session");
   for Building of List loop
      Check (To_String (Building.Name) = "Stale", "detached list content");
   end loop;

   List.Load;
   Check (List.Is_Empty, "new Memory session");
   IMO.Application.Shutdown;
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_buildings");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Buildings;
