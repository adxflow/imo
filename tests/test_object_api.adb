with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Test_Object_API is
   Haus, Reader : Haus_Type;
   Wohnung, W_Reader : Wohnung_Type;
   Haeuser : Haus_List_Type;
   Wohnungen : Wohnung_List_Type;
   Haus_Id, Wohnung_Id : Id_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;

   begin
      Haus.Save;
      raise Program_Error with "unbound Haus saved";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Wohnung.Delete;
      raise Program_Error with "unbound Wohnung deleted";
   exception
      when IMO.State_Error => null;
   end;

   begin
      Reader.Open (No_Id);
      raise Program_Error with "No_Id opened as Haus";
   exception
      when IMO.Not_Found => null;
   end;
   begin
      W_Reader.Open (No_Id);
      raise Program_Error with "No_Id opened as Wohnung";
   exception
      when IMO.Not_Found => null;
   end;

   Haus.Create;
   Haus.Set_Name ("Haus A");
   Haus.Set_Strasse ("Testweg 1");
   Haus.Set_PLZ ("79098");
   Haus.Set_Ort ("Freiburg");

   begin
      Haus.Delete;
      raise Program_Error with "unsaved Haus deleted";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Haus.Create;
      raise Program_Error with "bound Haus created again";
   exception
      when IMO.State_Error => null;
   end;

   Haus.Save;
   Haus_Id := Haus.Get_Id;
   Haus.Save;
   Check (Haus.Get_Id = Haus_Id and Haus_Id /= No_Id, "repeated Save retains ID");
   Haeuser.Load;
   Check (Haeuser.Count = 1, "repeated Save does not insert");
   Reader.Open (Haus_Id);
   Check (Reader.Get_Name = "Haus A" and Reader.Get_Strasse = "Testweg 1",
          "all Haus properties persisted");
   Check (Reader.Get_PLZ = "79098" and Reader.Get_Ort = "Freiburg",
          "postal data persisted");

   begin
      Haus.Open (Haus_Id);
      raise Program_Error with "bound Haus opened again";
   exception
      when IMO.State_Error => null;
   end;

   Wohnung.Create (Haus);
   Wohnung.Set_Name ("Wohnung A");
   Wohnung.Set_Flaeche (63.25);
   begin
      Wohnung.Delete;
      raise Program_Error with "unsaved Wohnung deleted";
   exception
      when IMO.State_Error => null;
   end;
   Wohnung.Save;
   Wohnung_Id := Wohnung.Get_Id;
   Wohnung.Save;
   Wohnungen.Load;
   Check (Wohnung.Get_Id = Wohnung_Id and Wohnungen.Count = 1,
          "Wohnung Save updates without inserting");
   W_Reader.Open (Wohnung_Id);
   Check (W_Reader.Get_Name = "Wohnung A" and W_Reader.Get_Flaeche = 63.25,
          "Wohnung properties persisted");
   Check (W_Reader.Get_Haus_Id = Haus_Id, "Wohnung parent persisted");

   begin
      Wohnung.Create (Haus);
      raise Program_Error with "bound Wohnung created again";
   exception
      when IMO.State_Error => null;
   end;
   begin
      Wohnung.Open (Wohnung_Id);
      raise Program_Error with "bound Wohnung opened again";
   exception
      when IMO.State_Error => null;
   end;

   -- Scope exit must neither insert a draft nor persist local edits.
   declare
      Draft : Haus_Type;
      Edit : Wohnung_Type;
   begin
      Draft.Create;
      Draft.Set_Name ("Not saved");
      Edit.Open (Wohnung_Id);
      Edit.Set_Name ("Not saved");
   end;
   Haeuser.Load;
   Wohnungen.Load;
   Check (Haeuser.Count = 1 and Wohnungen.Count = 1, "scope exit does not insert");
   Check (Wohnungen.First_Element.Get_Name = "Wohnung A", "scope exit does not save");

   Wohnung.Delete;
   Check (Wohnung.Get_Name = "" and Wohnung.Get_Flaeche = 0.0, "Delete clears local data");
   Wohnung.Create (Haus);
   Check (Wohnung.Get_Id = No_Id, "deleted handle can be reused");
   Wohnung.Set_Name ("Wohnung B");
   Wohnung.Set_Flaeche (25.00);
   Wohnung.Save;
   Check (Wohnung.Get_Id /= Wohnung_Id, "new Wohnung receives new ID");
   Wohnung.Delete;

   Haus.Delete;
   Check (Haus.Get_Name = "" and Haus.Get_Ort = "", "Haus Delete clears local data");
   Haus.Create;
   Check (Haus.Get_Id = No_Id, "deleted Haus handle can be reused");
   Haus.Set_Name ("Haus B");
   Haus.Save;
   Check (Haus.Get_Id /= Haus_Id, "new Haus receives new ID");
   Haus.Delete;
   Haeuser.Load;
   Wohnungen.Load;
   Check (Haeuser.Is_Empty and Wohnungen.Is_Empty, "explicit deletions complete");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_object_api");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Object_API;
