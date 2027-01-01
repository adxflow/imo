with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with IMO.Payments;
with IMO.Leases;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Lease_Selector;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Payments is
   Items : IMO.Payments.Payment_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Lease_Field : Selector_Field_Type;
   Date_Field : Entry_Field_Type;
   Amount_Field : Entry_Field_Type;
   Reference_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Lease_Field.Clear_Error;
      Date_Field.Clear_Error;
      Amount_Field.Clear_Error;
      Reference_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neue Zahlung");
      Table.Select_Row (0);
      Date_Field.Set_Text ("");
      Amount_Field.Set_Text ("");
      Reference_Field.Set_Text ("");
      Info_Field.Set_Text ("");
      Lease_Field.Select_Only_Item;
      Editor.Set_Status ("");
   end Reset_Form;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Payments.Payment_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Zahlung #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Lease_Field.Set_Id (Item.Lease_Id);
         Date_Field.Set_Text (Date_Image (Item.Date));
         Amount_Field.Set_Text (Money_Image (Item.Amount));
         Reference_Field.Set_Text (To_String (Item.Reference));
         Info_Field.Set_Text (To_String (Item.Info));
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Payments.Payment_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      IMO.GUI.Components.Lease_Selector.Load (Lease_Field);
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Lease_Field.Get_Caption (Item.Lease_Id)),
                         Text (Date_Image (Item.Date)),
                         Text (Money_Image (Item.Amount)),
                         Item.Reference,
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Payments.Payment_Type;
      Lease : IMO.Leases.Lease_Type;
      Lease_Id : constant Id_Type := Lease_Field.Get_Id;
      Date_Value : Time_Type := No_Time;
      Amount_Value : Amount_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Lease_Id = No_Id then
         Lease_Field.Set_Error ("Bitte auswählen");
      end if;
      begin
         Date_Value := Parse_Calendar_Date (Date_Field.Get_Text);
         if Date_Value = No_Time then
            Date_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Date_Field.Set_Error ("Datum im Format JJJJ-MM-TT");
      end;
      begin
         Amount_Value := Parse_Money (Amount_Field.Get_Text);
         if Amount_Value <= 0.0 then
            Amount_Field.Set_Error ("Betrag muss positiv sein");
         end if;
      exception
         when Constraint_Error =>
            Amount_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      if Lease_Field.Has_Error
        or else Date_Field.Has_Error
        or else Amount_Field.Has_Error
        or else Reference_Field.Has_Error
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
      Item.Set_Date (Date_Value);
      Item.Set_Amount (Amount_Value);
      Item.Set_Reference (Reference_Field.Get_Text);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Payments.Payment_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Zahlung",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Mietvertrag");
      Table.Add_Column ("Datum", 120);
      Table.Add_Column ("Betrag (€)", 120);
      Table.Add_Column ("Verwendungszweck", 140);
      Table.Add_Column ("Info", 140);
      Editor.Create (Parent, "Neue Zahlung", Perform'Access);
      Editor.Add_Selector (Lease_Field, "Mietvertrag");
      Editor.Add_Field (Date_Field, "Datum (JJJJ-MM-TT)");
      Editor.Add_Field (Amount_Field, "Betrag (€)");
      Editor.Add_Field (Reference_Field, "Verwendungszweck");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Payments;
