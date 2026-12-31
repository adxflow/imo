with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with IMO.Rents;
with IMO.Leases;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Lease_Selector;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Rents is
   Items : IMO.Rents.Rent_List_Type;
   Table_Card : NAT.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Lease_Field : Selector_Field_Type;
   Month_Field : Entry_Field_Type;
   Base_Rent_Field : Entry_Field_Type;
   Service_Charges_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Lease_Field.Clear_Error;
      Month_Field.Clear_Error;
      Base_Rent_Field.Clear_Error;
      Service_Charges_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Selected (False);
      Editor.Set_Title ("Neue Mietforderung");
      Table.Select_Row (0);
      Month_Field.Set_Text ("");
      Base_Rent_Field.Set_Text ("");
      Service_Charges_Field.Set_Text ("");
      Info_Field.Set_Text ("");
      Lease_Field.Select_Only_Item;
      Editor.Set_Status ("");
   end Reset_Form;

   procedure Set_Form (Item : IMO.Rents.Rent_Record_Type) is
   begin
      Lease_Field.Set_Id (Item.Lease_Id);
      Month_Field.Set_Text (Date_Image (Item.Month));
      Base_Rent_Field.Set_Text (Money_Image (Item.Base_Rent));
      Service_Charges_Field.Set_Text (Money_Image (Item.Service_Charges));
      Info_Field.Set_Text (To_String (Item.Info));
   end Set_Form;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Rents.Rent_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Selected (True);
         Editor.Set_Title ("Mietforderung #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Set_Form (Item);
      end;
   end Load_Form;

   procedure Copy_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Editor_Id = No_Id or else Row = 0 or else Row > Items.Count then
         Editor.Set_Status ("Bitte einen Datensatz auswählen.");
         return;
      end if;
      declare
         Item : constant IMO.Rents.Rent_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Reset_Form;
         Set_Form (Item);
      end;
   end Copy_Form;

   procedure Refresh is
      New_Items : IMO.Rents.Rent_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      IMO.GUI.Components.Lease_Selector.Load (Lease_Field);
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Lease_Field.Get_Caption (Item.Lease_Id)),
                         Text (Date_Image (Item.Month)),
                         Text (Money_Image (Item.Base_Rent)),
                         Text (Money_Image (Item.Service_Charges)),
                         Item.Info,
                         Text (Money_Image (IMO.Rents.Get_Total (Item)))));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Rents.Rent_Type;
      Lease : IMO.Leases.Lease_Type;
      Lease_Id : constant Id_Type := Lease_Field.Get_Id;
      Month_Value : Time_Type := No_Time;
      Base_Rent_Value : Amount_Type := 0.0;
      Service_Charges_Value : Amount_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Lease_Id = No_Id then
         Lease_Field.Set_Error ("Bitte auswählen");
      end if;
      begin
         Month_Value := Parse_Calendar_Date (Month_Field.Get_Text);
         if Month_Value = No_Time then
            Month_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Month_Field.Set_Error ("Datum im Format JJJJ-MM-TT");
      end;
      begin
         if Editor_Id /= No_Id or else Ada.Strings.Fixed.Trim (Base_Rent_Field.Get_Text, Both) /= "" then
            Base_Rent_Value := Parse_Money (Base_Rent_Field.Get_Text);
         end if;
      exception
         when Constraint_Error =>
            Base_Rent_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      begin
         if Editor_Id /= No_Id or else Ada.Strings.Fixed.Trim (Service_Charges_Field.Get_Text, Both) /= "" then
            Service_Charges_Value := Parse_Money (Service_Charges_Field.Get_Text);
         end if;
      exception
         when Constraint_Error =>
            Service_Charges_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      if Month_Value /= No_Time then
         declare
            Month_Text : constant String := Date_Image (Month_Value);
         begin
            if Month_Text (9 .. 10) /= "01" then
               Month_Field.Set_Error ("Erster Tag des Monats erforderlich");
            end if;
         end;
      end if;
      if Lease_Field.Has_Error
        or else Month_Field.Has_Error
        or else Base_Rent_Field.Has_Error
        or else Service_Charges_Field.Has_Error
        or else Info_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Lease.Open (Lease_Id);
         Item.Create (Lease);
      else
         Item.Open (Editor_Id);
         if Item.Get_Lease_Id /= Lease_Id then
            Lease_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      if Editor_Id /= No_Id and then Item.Get_Month /= Month_Value then
         Month_Field.Set_Error ("Änderung nicht erlaubt");
         return False;
      end if;
      Item.Set_Month (Month_Value);
      if Editor_Id /= No_Id or else Ada.Strings.Fixed.Trim (Base_Rent_Field.Get_Text, Both) /= "" then
         Item.Set_Base_Rent (Base_Rent_Value);
      end if;
      if Editor_Id /= No_Id or else Ada.Strings.Fixed.Trim (Service_Charges_Field.Get_Text, Both) /= "" then
         Item.Set_Service_Charges (Service_Charges_Value);
      end if;
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Rents.Rent_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Mietforderung",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Mietvertrag");
      Table.Add_Column ("Monat (JJJJ-MM-01)", 120);
      Table.Add_Column ("Kaltmiete (€)", 120);
      Table.Add_Column ("Nebenkosten (€)", 120);
      Table.Add_Column ("Info", 140);
      Table.Add_Column ("Gesamt (€)", 120);
      Editor.Create (Parent, "Neue Mietforderung", Perform'Access,
                     On_Copy => Copy_Form'Access);
      Editor.Add_Selector (Lease_Field, "Mietvertrag");
      Editor.Add_Field (Month_Field, "Monat (JJJJ-MM-01)");
      Editor.Add_Field (Base_Rent_Field, "Kaltmiete (€) (leer = Vertrag)");
      Editor.Add_Field (Service_Charges_Field, "Nebenkosten (€) (leer = Vertrag)");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Rents;
