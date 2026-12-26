with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

procedure Test_Validation is
   Haus : Haus_Type;
   Wohnung : Wohnung_Type;
   Haeuser : Haus_List_Type;
   Wohnungen : Wohnung_List_Type;
   Haus_Id, Wohnung_Id : Id_Type;
   Saved_Haus : Haus_Record_Type;
   Saved_Wohnung : Wohnung_Record_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;
   Haus.Create;
   Haus.Set_Name ("   ");
   begin
      Haus.Save;
      raise Program_Error with "blank Haus name accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Haeuser.Load;
   Check (Haus.Get_Id = No_Id and Haeuser.Is_Empty, "invalid draft not inserted");
   Haus.Set_Name ("Valid Haus");
   Haus.Save;
   Haus_Id := Haus.Get_Id;
   Haeuser.Load;
   Saved_Haus := Haeuser.First_Element;

   Haus.Set_Name ("");
   begin
      Haus.Save;
      raise Program_Error with "invalid Haus update accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Haeuser.Load;
   Check (Haeuser.Count = 1 and then Haeuser.First_Element = Saved_Haus,
          "failed Haus update leaves storage unchanged");
   Check (Haus.Get_Id = Haus_Id, "failed update retains Haus identity");
   Haus.Set_Name ("Corrected Haus");
   Haus.Save;

   Wohnung.Create (Haus);
   Wohnung.Set_Name ("   ");
   Wohnung.Set_Flaeche (25.00);
   begin
      Wohnung.Save;
      raise Program_Error with "blank Wohnung name accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Wohnung.Set_Name ("Valid Wohnung");
   Wohnung.Set_Flaeche (-1.00);
   begin
      Wohnung.Save;
      raise Program_Error with "negative area accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Wohnungen.Load;
   Check (Wohnung.Get_Id = No_Id and Wohnungen.Is_Empty, "invalid Wohnung not inserted");

   Wohnung.Set_Flaeche (0.01);
   Wohnung.Save;
   Wohnung_Id := Wohnung.Get_Id;
   Wohnungen.Load;
   Saved_Wohnung := Wohnungen.First_Element;
   Check (Saved_Wohnung.Get_Flaeche = 0.01, "small positive area accepted");

   Wohnung.Set_Name ("Local edit");
   Wohnung.Set_Flaeche (0.0);
   begin
      Wohnung.Save;
      raise Program_Error with "invalid Wohnung update accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Wohnungen.Load;
   Check (Wohnungen.Count = 1 and then Wohnungen.First_Element = Saved_Wohnung,
          "failed Wohnung update leaves storage unchanged");
   Check (Wohnung.Get_Id = Wohnung_Id, "failed update retains Wohnung identity");

   Wohnung.Set_Flaeche (20.50);
   Wohnung.Save;
   Wohnungen.Load;
   Check (Wohnung.Get_Id = Wohnung_Id and Wohnungen.Count = 1, "corrected update");
   Check (Wohnungen.First_Element.Get_Name = "Local edit" and
          Wohnungen.First_Element.Get_Flaeche = 20.50, "corrected data persisted");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_validation");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Validation;
