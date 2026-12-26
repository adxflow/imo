with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Test_Application is
   Haus, Fresh : Haus_Type;
   Wohnung : Wohnung_Type;
   Haeuser : Haus_List_Type;
   Wohnungen : Wohnung_List_Type;
   Haus_Id : Id_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   Check (not IMO.Application.Is_Initialized, "initial application state");
   IMO.Application.Shutdown;
   Check (not IMO.Application.Is_Initialized, "Shutdown is idempotent");

   begin
      Haeuser.Load;
      raise Program_Error with "Haus load without application";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Wohnungen.Load;
      raise Program_Error with "Wohnung load without application";
   exception
      when IMO.State_Error => null;
   end;

   IMO.Application.Initialize;
   Check (IMO.Application.Is_Initialized, "initialized");
   Haus.Create;
   Haus.Set_Name ("Session A");
   Haus.Save;
   Haus_Id := Haus.Get_Id;
   Wohnung.Create (Haus);
   Wohnung.Set_Name ("Wohnung A");
   Wohnung.Set_Flaeche (40.00);
   Wohnung.Save;
   Haeuser.Load;
   Wohnungen.Load;
   IMO.Application.Shutdown;
   Check (not IMO.Application.Is_Initialized, "shutdown state");

   -- Local values and list snapshots are independent of the context.
   Haus.Set_Name ("Local edit");
   Wohnung.Set_Flaeche (42.00);
   Check (Haus.Get_Name = "Local edit", "local Haus getter after shutdown");
   Check (Wohnung.Get_Flaeche = 42.00, "local Wohnung getter after shutdown");
   Check (Haeuser.First_Element.Get_Name = "Session A", "Haus snapshot retained");
   Check (Wohnungen.First_Element.Get_Flaeche = 40.00, "Wohnung snapshot retained");

   begin
      Haeuser.Load;
      raise Program_Error with "Haus load after shutdown";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Wohnungen.Load;
      raise Program_Error with "Wohnung load after shutdown";
   exception
      when IMO.State_Error => null;
   end;
   Check (Haeuser.Count = 1 and Wohnungen.Count = 1,
          "failed loads preserve both snapshots");

   IMO.Application.Initialize;
   Fresh.Create;
   Fresh.Set_Name ("Session B");
   Fresh.Save;
   Check (Fresh.Get_Id /= Haus_Id, "Memory identity not reused across sessions");

   begin
      Haus.Save;
      raise Program_Error with "stale Haus saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Wohnung.Delete;
      raise Program_Error with "stale Wohnung deleted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Check (Haus.Get_Id = Haus_Id, "stale Haus ID returned");
      raise Program_Error with "stale identity accepted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      declare
         New_Wohnung : Wohnung_Type;
      begin
         New_Wohnung.Create (Haus);
         raise Program_Error with "stale parent accepted";
      end;
   exception
      when IMO.State_Error => null;
   end;

   Haeuser.Load;
   Wohnungen.Load;
   Check (Haeuser.Count = 1 and Wohnungen.Is_Empty, "fresh Memory session");
   Check (Haeuser.First_Element.Get_Name = "Session B", "fresh entity intact");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_application");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Application;
