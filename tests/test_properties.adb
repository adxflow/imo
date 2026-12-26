with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;

procedure Test_Properties is
   use type IMO.State_Type;
   Estate, Other, Reader : Property_Type;
   First, Second, Pending : Building_Type;
   Properties : Property_List_Type;
   Buildings : Building_List_Type;
   Snapshot, Copy : Property_Record_Type;
   Id : Id_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   Check (Properties.Is_Empty, "empty Property list");
   IMO.Application.Initialize;

   Estate.Create;
   Check (Estate.Get_State = IMO.New_Object, "Property Create state");
   Check (Estate.Get_Id = No_Id, "new Property identity");
   begin
      Estate.Delete;
      raise Program_Error with "unsaved Property deleted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      First.Create (Estate);
      raise Program_Error with "unsaved Property accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Estate.Set_Name (" ");
   begin
      Estate.Save;
      raise Program_Error with "blank Property name accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Properties.Load;
   Check (Properties.Is_Empty, "invalid draft not inserted");
   Check (Estate.Get_State = IMO.New_Object, "failed Save preserves draft state");

   Estate.Set_Name ("Property A");
   Estate.Save;
   Id := Estate.Get_Id;
   Check (Estate.Get_State = IMO.Existing, "Property Save state");
   Estate.Save;
   Properties.Load;
   Check (Properties.Count = 1 and Estate.Get_Id = Id, "Save updates same Property");
   Snapshot := Properties.First_Element;
   Copy := Snapshot;
   Check (Copy = Snapshot, "Property record equality");
   Copy.Name := To_Unbounded_String ("Local edit");
   Check (not (Copy = Snapshot) and Copy.Id = Id, "record equality differs from identity");

   Reader.Open (Id);
   Check (Reader.Get_State = IMO.Existing, "Property Open state");
   Check (Reader.Get_Name = "Property A", "Property Open");
   Reader.Set_Name ("Updated Property");
   Reader.Save;
   Properties.Load;
   Check (To_String (Properties.First_Element.Name) = "Updated Property", "Property update saved");
   Check (To_String (Snapshot.Name) = "Property A", "detached snapshot retained");

   Other.Create;
   Other.Set_Name ("Property B");
   Other.Save;

   First.Create (Estate);
   First.Set_Name ("Building A");
   First.Save;
   Check (First.Get_Property_Id = Id, "Building parent identity");

   Second.Create (Estate);
   Second.Set_Name ("Building B");
   Second.Save;
   Pending.Create (Estate);
   Pending.Set_Name ("Draft Building");

   Buildings.Load (Other);
   Check (Buildings.Is_Empty, "Property without Building");
   Buildings.Load (Estate);
   Check (Buildings.Count = 2, "filtered by Property object");
   Buildings.Load (Snapshot);
   Check (Buildings.Count = 2, "filtered by Property record");
   for Building of Buildings loop
      Check (Building.Property_Id = Id, "record parent identity");
   end loop;

   begin
      Estate.Delete;
      raise Program_Error with "Property with Buildings deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Check (Estate.Get_State = IMO.Existing, "failed Delete preserves state");
   First.Delete;
   begin
      Estate.Delete;
      raise Program_Error with "Property with remaining Building deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Second.Delete;
   Estate.Delete;
   Check (Estate.Get_State = IMO.Unbound, "Property Delete state");
   Check (Estate.Get_Name = "", "deleted Property is cleared");
   begin
      Check (Estate.Get_Id = No_Id, "deleted Property identity");
      raise Program_Error with "deleted Property is still bound";
   exception
      when IMO.State_Error => null;
   end;

   begin
      Pending.Save;
      raise Program_Error with "Building with deleted parent saved";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Pending.Get_Id = No_Id, "orphan draft identity unchanged");

   First.Create (Other);
   First.Set_Name ("Building C");
   First.Save;
   Buildings.Load;
   Check (Buildings.Count = 1, "other Property Building retained");
   begin
      Buildings.Load (Snapshot);
      raise Program_Error with "deleted Property record accepted";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Buildings.Count = 1 and then
          Buildings.First_Element.Property_Id = Other.Get_Id,
          "failed filter preserves snapshot");

   First.Delete;
   Other.Delete;
   Properties.Load;
   Check (Properties.Is_Empty, "explicit Property deletion");

   Estate.Create;
   Estate.Set_Name ("Property C");
   Estate.Save;
   Check (Estate.Get_Id /= Id, "reused handle gets new identity");
   Properties.Load;
   IMO.Application.Shutdown;
   Check (Properties.Count = 1, "Property list remains readable after shutdown");
   IMO.Application.Initialize;
   begin
      Estate.Save;
      raise Program_Error with "stale Property saved";
   exception
      when IMO.State_Error => null;
   end;
   Properties.Load;
   Check (Properties.Is_Empty, "Property Memory reset");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_properties");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Properties;
