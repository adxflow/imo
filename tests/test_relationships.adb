with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Test_Relationships is

   Root_Property : Property_Type;
   Building, Empty_Building : Building_Type;
   Buildings : Building_List_Type;
   Units : Unit_List_Type;
   First, Second, Pending : Unit_Type;
   Building_Id : Id_Type;
   Detached : Building_Record_Type;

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

   -- The saved parent outlives the Ada object that created it.
   declare
      Parent : Building_Type;
   begin
      Parent.Create (Root_Property);
      Parent.Set_Name ("Parent");
      Parent.Save;
      Building_Id := Parent.Get_Id;
      First.Create (Parent);
      First.Set_Name ("First");
      First.Set_Area (35.00);
   end;
   First.Save;
   Building.Open (Building_Id);
   Second.Create (Building);
   Second.Set_Name ("Second");
   Second.Set_Area (45.00);
   Second.Save;
   Pending.Create (Building);
   Pending.Set_Name ("Pending");
   Pending.Set_Area (20.00);

   Buildings.Load;
   Detached := Buildings.First_Element;
   Units.Load (Detached);
   Check (Units.Count = 2, "saved children via detached parent record");
   Empty_Building.Create (Root_Property);
   Empty_Building.Set_Name ("No children");
   Empty_Building.Save;

   begin
      Building.Delete;
      raise Program_Error with "parent with two children deleted";
   exception
      when IMO.Data_Error => null;
   end;
   First.Delete;
   begin
      Building.Delete;
      raise Program_Error with "parent with one remaining child deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Units.Load (Building);
   Check (Units.Count = 1 and Building.Get_Id = Building_Id,
          "failed parent deletion preserves remaining child");

   Second.Delete;
   Building.Delete;
   Units.Load (Empty_Building);
   Check (Units.Is_Empty, "empty parent filter");

   begin
      Pending.Save;
      raise Program_Error with "pending child saved with a deleted parent";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Pending.Get_Id = No_Id, "orphan draft identity remains unassigned");

   -- Keep a nonempty snapshot when a detached deleted parent is rejected.
   declare
      Item : Unit_Type;
   begin
      Item.Create (Empty_Building);
      Item.Set_Name ("Other child");
      Item.Set_Area (25.00);
      Item.Save;
   end;
   Units.Load;
   Check (Units.Count = 1, "other child exists");
   begin
      Units.Load (Detached);
      raise Program_Error with "deleted parent record accepted";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Units.Count = 1 and then
          Units.First_Element.Get_Building_Id = Empty_Building.Get_Id,
          "failed relationship filter preserves prior snapshot");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_relationships");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Relationships;
