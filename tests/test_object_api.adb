with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Test_Object_API is

   Root_Property : Property_Type;
   Building, Reader : Building_Type;
   Unit, W_Reader : Unit_Type;
   Buildings : Building_List_Type;
   Units : Unit_List_Type;
   Building_Id, Unit_Id : Id_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Check_State
     (Item : IMO.Object_Type'Class;
      Unbound, Current, Saved : Boolean)
   is
   begin
      Check (Item.Has_Valid_State, "structural invariant");
      Check (Item.Is_Unbound = Unbound, "unbound state");
      Check (Item.Is_Current = Current, "current session state");
      Check (Item.Is_Saved = Saved, "saved state");
   end Check_State;

   procedure Save_Through_Base (Item : in out IMO.Object_Type'Class) is
   begin
      Item.Save;
   end Save_Through_Base;

begin
   Check_State (Root_Property, True, False, False);
   Check_State (Building, True, False, False);
   Check_State (Unit, True, False, False);
   IMO.Application.Initialize;
   Root_Property.Create;
   Check_State (Root_Property, False, True, False);
   Root_Property.Set_Name ("Property A");
   Save_Through_Base (Root_Property);
   Check_State (Root_Property, False, True, True);

   begin
      Building.Save;
      raise Program_Error with "unbound Building saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Unit.Delete;
      raise Program_Error with "unbound Unit deleted";
   exception
      when IMO.State_Error => null;
   end;

   begin
      Reader.Open (No_Id);
      raise Program_Error with "No_Id opened as Building";
   exception
      when IMO.Not_Found => null;
   end;
   begin
      W_Reader.Open (No_Id);
      raise Program_Error with "No_Id opened as Unit";
   exception
      when IMO.Not_Found => null;
   end;

   Check_State (Reader, True, False, False);
   Check_State (W_Reader, True, False, False);

   Building.Create (Root_Property);
   Check_State (Building, False, True, False);
   begin
      Save_Through_Base (Building);
      raise Program_Error with "invalid Building saved through base type";
   exception
      when IMO.Data_Error => null;
   end;
   Check_State (Building, False, True, False);
   Check (Building.Get_Id = No_Id, "failed Save preserves draft identity");
   Building.Set_Name ("Building A");
   Building.Set_Street ("Testweg 1");
   Building.Set_Postal_Code ("79098");
   Building.Set_City ("Freiburg");

   begin
      Building.Delete;
      raise Program_Error with "unsaved Building deleted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Building.Create (Root_Property);
      raise Program_Error with "bound Building created again";
   exception
      when IMO.State_Error => null;
   end;

   Save_Through_Base (Building);
   Check_State (Building, False, True, True);
   Building_Id := Building.Get_Id;
   Building.Save;
   Check (Building.Get_Id = Building_Id and Building_Id /= No_Id, "repeated Save retains ID");
   Buildings.Load;
   Check (Buildings.Count = 1, "repeated Save does not insert");
   Reader.Open (Building_Id);
   Check_State (Reader, False, True, True);
   Check (Reader.Get_Name = "Building A" and Reader.Get_Street = "Testweg 1",
          "all Building properties persisted");
   Check (Reader.Get_Postal_Code = "79098" and Reader.Get_City = "Freiburg",
          "postal data persisted");

   begin
      Building.Open (Building_Id);
      raise Program_Error with "bound Building opened again";
   exception
      when IMO.State_Error => null;
   end;

   Unit.Create (Building);
   Unit.Set_Name ("Unit A");
   Unit.Set_Area (63.25);
   begin
      Unit.Delete;
      raise Program_Error with "unsaved Unit deleted";
   exception
      when IMO.State_Error => null;
   end;
   Save_Through_Base (Unit);
   Check_State (Unit, False, True, True);
   Unit_Id := Unit.Get_Id;
   Unit.Save;
   Units.Load;
   Check (Unit.Get_Id = Unit_Id and Units.Count = 1,
          "Unit Save updates without inserting");
   W_Reader.Open (Unit_Id);
   Check (W_Reader.Get_Name = "Unit A" and W_Reader.Get_Area = 63.25,
          "Unit properties persisted");
   Check (W_Reader.Get_Building_Id = Building_Id, "Unit parent persisted");

   begin
      Unit.Create (Building);
      raise Program_Error with "bound Unit created again";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Unit.Open (Unit_Id);
      raise Program_Error with "bound Unit opened again";
   exception
      when IMO.State_Error => null;
   end;

   -- Scope exit must neither insert a draft nor persist local edits.
   declare
      Draft : Building_Type;
      Edit : Unit_Type;
   begin
      Draft.Create (Root_Property);
      Draft.Set_Name ("Not saved");
      Edit.Open (Unit_Id);
      Edit.Set_Name ("Not saved");
   end;
   Buildings.Load;
   Units.Load;
   Check (Buildings.Count = 1 and Units.Count = 1, "scope exit does not insert");
   Check (To_String (Units.First_Element.Name) = "Unit A", "scope exit does not save");

   begin
      IMO.Delete (IMO.Object_Type'Class (Building));
      raise Program_Error with "referenced Building deleted through base type";
   exception
      when IMO.Data_Error => null;
   end;
   Check_State (Building, False, True, True);

   IMO.Delete (IMO.Object_Type'Class (Unit));
   Check_State (Unit, True, False, False);
   Check (Unit.Get_Name = "" and Unit.Get_Area = 0.0, "Delete clears local data");
   begin
      Check (Unit.Get_Id = No_Id, "deleted Unit identity");
      raise Program_Error with "deleted Unit is still bound";
   exception
      when IMO.State_Error => null;
   end;
   Unit.Create (Building);
   Check (Unit.Get_Id = No_Id, "deleted handle can be reused");
   Unit.Set_Name ("Unit B");
   Unit.Set_Area (25.00);
   Unit.Save;
   Check (Unit.Get_Id /= Unit_Id, "new Unit receives new ID");
   Unit.Delete;

   Building.Delete;
   Check (Building.Get_Name = "" and Building.Get_City = "", "Building Delete clears local data");
   begin
      Check (Building.Get_Id = No_Id, "deleted Building identity");
      raise Program_Error with "deleted Building is still bound";
   exception
      when IMO.State_Error => null;
   end;
   Building.Create (Root_Property);
   Check (Building.Get_Id = No_Id, "deleted Building handle can be reused");
   Building.Set_Name ("Building B");
   Building.Save;
   Check (Building.Get_Id /= Building_Id, "new Building receives new ID");
   Building.Delete;
   Buildings.Load;
   Units.Load;
   Check (Buildings.Is_Empty and Units.Is_Empty, "explicit deletions complete");
   IMO.Application.Shutdown;
   Check_State (Root_Property, False, False, False);
   Check_State (Reader, False, False, False);
   Check_State (Unit, True, False, False);
   Put_Line ("PASS: test_object_api");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Object_API;
