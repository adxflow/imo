with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Test_Application is
   use type IMO.State_Type;

   Root_Property, Fresh_Property, Draft_Property : Property_Type;
   Building, Fresh, Draft_Building : Building_Type;
   Unit, Draft_Unit : Unit_Type;
   Buildings : Building_List_Type;
   Units : Unit_List_Type;
   Building_Id : Id_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Check_Stale_States is
   begin
      begin
         Check (Root_Property.Get_State = IMO.Unbound, "unexpected Root_Property state");
         raise Program_Error with "stale Root_Property state returned";
      exception
         when IMO.State_Error => null;
      end;
      begin
         Check (Building.Get_State = IMO.Unbound, "unexpected Building state");
         raise Program_Error with "stale Building state returned";
      exception
         when IMO.State_Error => null;
      end;
      begin
         Check (Unit.Get_State = IMO.Unbound, "unexpected Unit state");
         raise Program_Error with "stale Unit state returned";
      exception
         when IMO.State_Error => null;
      end;
      begin
         Check (Draft_Property.Get_State = IMO.Unbound, "unexpected Draft_Property state");
         raise Program_Error with "stale Draft_Property state returned";
      exception
         when IMO.State_Error => null;
      end;
      begin
         Check (Draft_Building.Get_State = IMO.Unbound, "unexpected Draft_Building state");
         raise Program_Error with "stale Draft_Building state returned";
      exception
         when IMO.State_Error => null;
      end;
      begin
         Check (Draft_Unit.Get_State = IMO.Unbound, "unexpected Draft_Unit state");
         raise Program_Error with "stale Draft_Unit state returned";
      exception
         when IMO.State_Error => null;
      end;
   end Check_Stale_States;

begin
   Check (Root_Property.Get_State = IMO.Unbound and
          Building.Get_State = IMO.Unbound and Unit.Get_State = IMO.Unbound,
          "unbound state without initialized application");
   Check (not IMO.Application.Is_Initialized, "initial application state");
   IMO.Application.Shutdown;
   Check (not IMO.Application.Is_Initialized, "Shutdown is idempotent");

   begin
      Buildings.Load;
      raise Program_Error with "Building load without application";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Units.Load;
      raise Program_Error with "Unit load without application";
   exception
      when IMO.State_Error => null;
   end;

   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;
   Check (IMO.Application.Is_Initialized, "initialized");
   Building.Create (Root_Property);
   Building.Set_Name ("Session A");
   Building.Save;
   Building_Id := Building.Get_Id;
   Unit.Create (Building);
   Unit.Set_Name ("Unit A");
   Unit.Set_Area (40.00);
   Unit.Save;

   Draft_Property.Create;
   Draft_Property.Set_Name ("Draft Property");
   Draft_Building.Create (Root_Property);
   Draft_Building.Set_Name ("Draft Building");
   Draft_Unit.Create (Building);
   Draft_Unit.Set_Name ("Draft Unit");
   Draft_Unit.Set_Area (12.50);
   Check (Draft_Property.Get_Id = No_Id and Draft_Building.Get_Id = No_Id and
          Draft_Unit.Get_Id = No_Id, "bound drafts have no assigned identity");
   Check (Root_Property.Get_State = IMO.Existing and
          Building.Get_State = IMO.Existing and Unit.Get_State = IMO.Existing,
          "saved objects have Existing state");
   Check (Draft_Property.Get_State = IMO.New_Object and
          Draft_Building.Get_State = IMO.New_Object and
          Draft_Unit.Get_State = IMO.New_Object,
          "drafts have New_Object state");
   Buildings.Load;
   Units.Load;
   IMO.Application.Shutdown;
   Check (not IMO.Application.Is_Initialized, "shutdown state");
   Check_Stale_States;
   Check (Fresh_Property.Get_State = IMO.Unbound and Fresh.Get_State = IMO.Unbound,
          "unbound objects remain queryable after shutdown");

   -- Local values and list snapshots are independent of the context.
   Building.Set_Name ("Local edit");
   Unit.Set_Area (42.00);
   Check (Building.Get_Name = "Local edit", "local Building getter after shutdown");
   Check (Unit.Get_Area = 42.00, "local Unit getter after shutdown");
   Check (To_String (Buildings.First_Element.Name) = "Session A", "Building snapshot retained");
   Check (Units.First_Element.Area = 40.00, "Unit snapshot retained");

   begin
      Buildings.Load;
      raise Program_Error with "Building load after shutdown";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Units.Load;
      raise Program_Error with "Unit load after shutdown";
   exception
      when IMO.State_Error => null;
   end;
   Check (Buildings.Count = 1 and Units.Count = 1,
          "failed loads preserve both snapshots");

   IMO.Application.Initialize;
   Fresh_Property.Create;
   Fresh_Property.Set_Name ("Property B");
   Fresh_Property.Save;
   Fresh.Create (Fresh_Property);
   Fresh.Set_Name ("Session B");
   Fresh.Save;
   Check (Fresh.Get_Id /= Building_Id, "Memory identity not reused across sessions");

   Check_Stale_States;

   -- A draft with No_Id must also be rejected after a session change.
   begin
      Draft_Property.Save;
      raise Program_Error with "stale Property draft saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Draft_Building.Save;
      raise Program_Error with "stale Building draft saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Draft_Unit.Save;
      raise Program_Error with "stale Unit draft saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Draft_Property.Create;
      raise Program_Error with "stale bound draft implicitly rebound";
   exception
      when IMO.State_Error => null;
   end;

   begin
      Building.Save;
      raise Program_Error with "stale Building saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Unit.Delete;
      raise Program_Error with "stale Unit deleted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Check (Building.Get_Id = Building_Id, "stale Building ID returned");
      raise Program_Error with "stale identity accepted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      declare
         New_Unit : Unit_Type;
      begin
         New_Unit.Create (Building);
         raise Program_Error with "stale parent accepted";
      end;
   exception
      when IMO.State_Error => null;
   end;

   Buildings.Load;
   Units.Load;
   Check (Buildings.Count = 1 and Units.Is_Empty, "fresh Memory session");
   Check (To_String (Buildings.First_Element.Name) = "Session B", "fresh entity intact");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_application");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Application;
