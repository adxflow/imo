with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Haeuser; use IMO.Model.Haeuser;
with IMO.Model.Wohnungen; use IMO.Model.Wohnungen;

procedure Test_Model is
   Haus : Haus_Record_Type;
   Wohnung : Wohnung_Record_Type;
   Haeuser : Haus_Vectors.Vector;
   Wohnungen : Wohnung_Vectors.Vector;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   -- The model needs neither Application.Initialize nor any storage.
   Check (Haus.Get_Id = No_Id, "default Haus identity");
   Check (Wohnung.Get_Id = No_Id, "default Wohnung identity");
   Haus.Id := 1;
   Haus.Name := To_Unbounded_String ("Haus A");
   Wohnung.Id := 2;
   Wohnung.Haus_Id := Haus.Get_Id;
   Wohnung.Name := To_Unbounded_String ("Wohnung A");
   Wohnung.Flaeche := 85.50;
   Haeuser.Append (Haus);
   Wohnungen.Append (Wohnung);

   for H of Haeuser loop
      Check (H.Get_Name = "Haus A", "model Haus getter");
   end loop;
   for W of Wohnungen loop
      Check (W.Get_Haus_Id = Haus.Get_Id, "model relation");
      Check (W.Get_Name = "Wohnung A", "model Wohnung getter");
      Check (W.Get_Flaeche = 85.50, "model area");
   end loop;
   Put_Line ("PASS: test_model");
end Test_Model;
