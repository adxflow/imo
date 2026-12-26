with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units;
with IMO.Model.Units;

procedure Test_Units is

   Root_Property : Property_Type;
   package W renames IMO.Units;

   Building_A, Building_B : Building_Type;
   Building_List : Building_List_Type;
   Item, Other, Pending : W.Unit_Type;
   List : W.Unit_List_Type;
   Snapshot : W.Unit_Record_Type;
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
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;
   Check (List.Is_Empty, "empty list");

   Building_A.Create (Root_Property);
   Building_A.Set_Name ("Building A");
   begin
      Item.Create (Building_A);
      raise Program_Error with "Unsaved Building accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Building_A.Save;

   Building_B.Create (Root_Property);
   Building_B.Set_Name ("Building B");
   Building_B.Save;

   Item.Create (Building_A);
   Check (Item.Get_Id = No_Id, "new Unit");
   Check (Item.Get_Floor = 0, "default ground floor");
   Check (Item.Get_Info = "", "default empty info");
   Check (Item.Get_Building_Id = Building_A.Get_Id, "parent association");

   List.Load;
   Check (List.Is_Empty, "Create does not insert");

   Item.Set_Name ("Unit A");
   begin
      Item.Save;
      raise Program_Error with "Zero area accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Item.Set_Area (85.50);
   Item.Set_Floor (2);
   Item.Set_Info ("Test info");
   Check (Item.Get_Floor = 2, "editable Floor getter");
   Item.Save;
   Id := Item.Get_Id;

   List.Load;
   Check (List.Count = 1, "all Units before second Unit");
   declare
      Unsaved_Building : Building_Record_Type;
   begin
      begin
         List.Load (Unsaved_Building);
         raise Program_Error with "No_Id record filter accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Check (List.Count = 1, "invalid filter preserves snapshot");
   end;
   List.Load (Building_B);
   Check (List.Is_Empty, "Building without Units returns empty list");

   Other.Create (Building_B);
   Other.Set_Name ("Unit B");
   Other.Set_Area (62.00);
   Other.Set_Floor (-1);
   Other.Save;

   List.Load;
   Check (List.Count = 2, "all Units");
   List.Load (Building_A);
   Check (List.Count = 1, "filtered by Building A");

   for Unit of List loop
      N := N + 1;
      Check (Unit.Id = Id, "filtered identity");
      Check (To_String (Unit.Name) = "Unit A", "filtered name");
      Check (Unit.Building_Id = Building_A.Get_Id, "parent identity");
      Check (Unit.Area = 85.50, "exact area");
      Check (Unit.Floor = 2, "saved floor in list");
      Check (To_String (Unit.Info) = "Test info", "saved info in list");
      Snapshot := Unit;
   end loop;
   Check (N = 1, "native iteration");

   declare
      Model_Record : constant IMO.Model.Units.Unit_Record_Type := Snapshot;
      Public_Record : constant W.Unit_Record_Type := Model_Record;
      Model_List : constant IMO.Model.Units.Unit_Vectors.Vector :=
        W.Unit_Vectors.Vector (List);
   begin
      Check (To_String (Public_Record.Name) = "Unit A", "public record name");
      Check (Public_Record.Floor = 2, "public record floor");
      Check (W."=" (Public_Record, Snapshot), "public record equality");
      Check (Model_List.First_Element.Building_Id = Building_A.Get_Id,
             "shared Unit vector type");
   end;

   declare
      use W;
      Copy : Unit_Record_Type := Snapshot;
   begin
      Check (Copy = Snapshot, "identical Unit records");

      Copy.Name := To_Unbounded_String ("Other name");
      Check (Copy.Id = Snapshot.Id, "same Unit identity");
      Check (not (Copy = Snapshot), "different Unit name");

      Copy := Snapshot;
      Copy.Area := 90.25;
      Check (not (Copy = Snapshot), "different Unit area");

      Copy := Snapshot;
      Copy.Floor := 3;
      Check (not (Copy = Snapshot), "different Unit floor");

      Copy := Snapshot;
      Copy.Building_Id := Building_B.Get_Id;
      Check (not (Copy = Snapshot), "different Unit parent");

      Copy := Snapshot;
      Copy.Id := Other.Get_Id;
      Check (not (Copy = Snapshot), "different Unit identity");

      Copy := Snapshot;
      Check (Copy = Snapshot, "restored Unit record equality");
   end;

   Building_List.Load;
   for Building of Building_List loop
      List.Load (Building);
      Check (List.Count = 1, "filter via detached Building record");
      for Unit of List loop
         Check (Unit.Building_Id = Building.Id, "record filter identity");
      end loop;
   end loop;

   declare
      Edited : W.Unit_Type;
   begin
      Edited.Open (Id);
      Check (Edited.Get_Floor = 2, "floor loaded by Open");
      Check (Edited.Get_Info = "Test info", "info loaded by Open");
      Edited.Set_Info ("Updated info");
      Edited.Set_Area (90.25);
      Edited.Set_Floor (3);
      Edited.Save;
   end;

   List.Load (Building_A);
   for Unit of List loop
      Check (Unit.Area = 90.25, "update saved");
      Check (Unit.Floor = 3, "updated floor saved");
      Check (To_String (Unit.Info) = "Updated info", "updated info saved");
      Check (Unit.Id = Snapshot.Id, "updated Unit retains identity");
      Check (not W."=" (Unit, Snapshot), "updated Unit differs from old snapshot");
   end loop;
   Check (Snapshot.Area = 85.50, "detached snapshot unchanged");
   Check (Snapshot.Floor = 2, "old floor snapshot unchanged");

   List.Clear;
   Check (List.Is_Empty, "clear list");
   List.Load (Building_A);
   Check (List.Count = 1, "clear does not delete");

   begin
      Building_A.Delete;
      raise Program_Error with "Building with Unit deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Check (Building_A.Get_Name = "Building A", "failed deletion preserves handle");

   Pending.Create (Building_A);
   Pending.Set_Name ("Pending");
   Pending.Set_Area (50.0);

   Item.Delete;
   Check (Item.Get_Floor = 0, "Delete resets floor");
   Check (Item.Get_Info = "", "Delete resets info");
   Building_A.Delete;

   begin
      Pending.Save;
      raise Program_Error with "Orphan Unit saved";
   exception
      when IMO.Not_Found => null;
   end;

   List.Load;
   Check (List.Count = 1, "only Building B Unit remains");

   begin
      List.Load (Building_A);
      raise Program_Error with "Unbound Building filter accepted";
   exception
      when IMO.State_Error => null;
   end;
   Check (List.Count = 1, "failed Load leaves prior snapshot intact");

   IMO.Application.Shutdown;
   Check (List.Count = 1, "detached list survives Shutdown");
   for Unit of List loop
      Check (To_String (Unit.Name) = "Unit B", "detached list content after Shutdown");
      Check (Unit.Floor = -1, "negative floor retained after Shutdown");
   end loop;
   Check (To_String (Snapshot.Name) = "Unit A", "record survives Shutdown");
   IMO.Application.Initialize;

   begin
      Other.Save;
      raise Program_Error with "Stale Unit accepted";
   exception
      when IMO.State_Error => null;
   end;

   List.Load;
   Check (List.Is_Empty, "new Memory session");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_units");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Units;
