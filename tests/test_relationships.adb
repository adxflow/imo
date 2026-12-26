with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Test_Relationships is
   Haus, Empty_Haus : Haus_Type;
   Haeuser : Haus_List_Type;
   Wohnungen : Wohnung_List_Type;
   First, Second, Pending : Wohnung_Type;
   Haus_Id : Id_Type;
   Detached : Haus_Record_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;

   -- The saved parent outlives the Ada object that created it.
   declare
      Parent : Haus_Type;
   begin
      Parent.Create;
      Parent.Set_Name ("Parent");
      Parent.Save;
      Haus_Id := Parent.Get_Id;
      First.Create (Parent);
      First.Set_Name ("First");
      First.Set_Flaeche (35.00);
   end;
   First.Save;
   Haus.Open (Haus_Id);
   Second.Create (Haus);
   Second.Set_Name ("Second");
   Second.Set_Flaeche (45.00);
   Second.Save;
   Pending.Create (Haus);
   Pending.Set_Name ("Pending");
   Pending.Set_Flaeche (20.00);

   Haeuser.Load;
   Detached := Haeuser.First_Element;
   Wohnungen.Load (Detached);
   Check (Wohnungen.Count = 2, "saved children via detached parent record");
   Empty_Haus.Create;
   Empty_Haus.Set_Name ("No children");
   Empty_Haus.Save;

   begin
      Haus.Delete;
      raise Program_Error with "parent with two children deleted";
   exception
      when IMO.Data_Error => null;
   end;
   First.Delete;
   begin
      Haus.Delete;
      raise Program_Error with "parent with one remaining child deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Wohnungen.Load (Haus);
   Check (Wohnungen.Count = 1 and Haus.Get_Id = Haus_Id,
          "failed parent deletion preserves remaining child");

   Second.Delete;
   Haus.Delete;
   Wohnungen.Load (Empty_Haus);
   Check (Wohnungen.Is_Empty, "empty parent filter");

   begin
      Pending.Save;
      raise Program_Error with "pending child saved with a deleted parent";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Pending.Get_Id = No_Id, "orphan draft identity remains unassigned");

   -- Keep a nonempty snapshot when a detached deleted parent is rejected.
   declare
      Item : Wohnung_Type;
   begin
      Item.Create (Empty_Haus);
      Item.Set_Name ("Other child");
      Item.Set_Flaeche (25.00);
      Item.Save;
   end;
   Wohnungen.Load;
   Check (Wohnungen.Count = 1, "other child exists");
   begin
      Wohnungen.Load (Detached);
      raise Program_Error with "deleted parent record accepted";
   exception
      when IMO.Not_Found => null;
   end;
   Check (Wohnungen.Count = 1 and then
          Wohnungen.First_Element.Get_Haus_Id = Empty_Haus.Get_Id,
          "failed relationship filter preserves prior snapshot");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_relationships");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Relationships;
