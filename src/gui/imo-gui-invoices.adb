with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Invoices;
with IMO.Buildings;
with IMO.Bank_Transactions;
with Ada.Calendar;
with NAT.GUI.Checkboxes;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Invoices is
   Items : IMO.Invoices.Invoice_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Building_Field : Selector_Field_Type;
   Number_Field : Entry_Field_Type;
   Date_Field : Entry_Field_Type;
   Due_Date_Field : Entry_Field_Type;
   Supplier_Field : Entry_Field_Type;
   Amount_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Allocatable_Field : NAT.GUI.Checkboxes.Checkbox_Type;
   Editor_Id : Id_Type := No_Id;
   Pending_Transaction_Id : Id_Type := No_Id;

   function Amount_Image (Value : Amount_Type) return String is
      S : String := Ada.Strings.Fixed.Trim (Amount_Type'Image (Value), Both);
   begin
      for C of S loop
         if C = '.' then C := ','; end if;
      end loop;
      return S;
   end Amount_Image;

   function Parse_Amount (Value : String) return Amount_Type is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
      Separator : Boolean := False;
      Fraction : Natural := 0;
      Whole : Natural := 0;
   begin
      for C of S loop
         if C in '0' .. '9' then
            if Separator then Fraction := Fraction + 1;
            else Whole := Whole + 1;
            end if;
         elsif C in '.' | ',' and then not Separator and then Whole > 0 then
            Separator := True;
            C := '.';
         else
            raise Constraint_Error with "Invalid amount";
         end if;
      end loop;
      if Whole = 0 or else (Separator and then Fraction not in 1 .. 2) then
         raise Constraint_Error with "Invalid amount precision";
      end if;
      return Amount_Type'Value (S);
   end Parse_Amount;

   procedure Clear_Errors is
   begin
      Building_Field.Clear_Error;
      Number_Field.Clear_Error;
      Date_Field.Clear_Error;
      Due_Date_Field.Clear_Error;
      Supplier_Field.Clear_Error;
      Amount_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Pending_Transaction_Id := No_Id;
      Editor.Set_Title ("Neue Rechnung");
      Table.Select_Row (0);
      Number_Field.Set_Text ("");
      Date_Field.Set_Text ("");
      Due_Date_Field.Set_Text ("");
      Supplier_Field.Set_Text ("");
      Amount_Field.Set_Text ("");
      Info_Field.Set_Text ("");
      Allocatable_Field.Set_Checked (False);
      Building_Field.Select_Only_Item;
      Editor.Set_Status ("");
   end Reset_Form;

   procedure Prepare_From_Bank_Transaction (Transaction : IMO.Bank_Transactions.Bank_Transaction_Record_Type) is
   begin
      Reset_Form;
      Pending_Transaction_Id := Transaction.Id;
      Editor.Set_Title ("Neue Rechnung aus Kontoumsatz #" & Image (Transaction.Id));
      Supplier_Field.Set_Text (To_String (Transaction.Counterparty_Name));
      Date_Field.Set_Text (Date_Image (Transaction.Booking_Date));
      Amount_Field.Set_Text (Amount_Image (-Transaction.Amount));
      Info_Field.Set_Text (To_String (Transaction.Purpose));
      Editor.Set_Status ("Gebäude und Rechnungsnummer ergänzen; Rechnungsdatum prüfen und speichern.");
   end Prepare_From_Bank_Transaction;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Invoices.Invoice_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Pending_Transaction_Id := No_Id;
         Editor.Set_Title ("Rechnung #" & Image (Editor_Id) &
                           (if Item.Bank_Transaction_Id = No_Id then "" else
                              " – Kontoumsatz #" & Image (Item.Bank_Transaction_Id)));
         Editor.Set_Status ("");
         Number_Field.Set_Text (To_String (Item.Number));
         Date_Field.Set_Text (Date_Image (Item.Date));
         Due_Date_Field.Set_Text (Date_Image (Item.Due_Date));
         Supplier_Field.Set_Text (To_String (Item.Supplier));
         Amount_Field.Set_Text (Amount_Image (Item.Amount));
         Info_Field.Set_Text (To_String (Item.Info));
         Allocatable_Field.Set_Checked (Item.Allocatable);
         Building_Field.Set_Id (Item.Building_Id);
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Invoices.Invoice_List_Type;
      Building_List : IMO.Buildings.Building_List_Type;
   begin
      New_Items.Load;
      Building_List.Load;
      Items := New_Items;
      Building_Field.Clear;
      for Item of Building_List loop
         Building_Field.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Number,
                         Text (Building_Field.Get_Caption (Item.Building_Id)),
                         Text (Date_Image (Item.Date)),
                         Text (Date_Image (Item.Due_Date)),
                         Item.Supplier,
                         Text (Amount_Image (Item.Amount)),
                         Item.Info,
                         Text (if Item.Allocatable then "Ja" else "Nein"),
                         Text (if Item.Bank_Transaction_Id = No_Id then "" else Image (Item.Bank_Transaction_Id))));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Invoices.Invoice_Type;
      Parent : IMO.Buildings.Building_Type;
      Parent_Id : constant Id_Type := Building_Field.Get_Id;
      Date, Due_Date : Time_Type := No_Time;
      Previous_Date, Previous_Due_Date : Time_Type := No_Time;
      Amount : Amount_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Parent_Id = No_Id then
         Building_Field.Set_Error ("Bitte auswählen");
      end if;
      for Record_Item of Items loop
         if Record_Item.Id = Editor_Id then
            Previous_Date := Record_Item.Date;
            Previous_Due_Date := Record_Item.Due_Date;
            exit;
         end if;
      end loop;
      if Ada.Strings.Fixed.Trim (Number_Field.Get_Text, Both) = "" then
         Number_Field.Set_Error ("Pflichtfeld");
      end if;
      begin
         Date := Parse_Date (Date_Field.Get_Text, Previous_Date);
         if Date = No_Time then
            Date_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Date_Field.Set_Error ("Ungültiges Datum");
      end;
      begin
         Due_Date := Parse_Date (Due_Date_Field.Get_Text, Previous_Due_Date);
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Due_Date_Field.Set_Error ("Ungültiges Datum");
      end;
      if Date /= No_Time and then Due_Date /= No_Time
        and then Due_Date < Date
      then
         Due_Date_Field.Set_Error ("Vor Rechnungsdatum");
      end if;
      if Ada.Strings.Fixed.Trim (Supplier_Field.Get_Text, Both) = "" then
         Supplier_Field.Set_Error ("Pflichtfeld");
      end if;
      begin
         Amount := Parse_Amount (Amount_Field.Get_Text);
         if Amount <= 0.0 then
            Amount_Field.Set_Error ("Betrag muss positiv sein");
         end if;
      exception
         when Constraint_Error =>
            Amount_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      if Building_Field.Has_Error
        or else Number_Field.Has_Error or else Date_Field.Has_Error
        or else Due_Date_Field.Has_Error or else Supplier_Field.Has_Error
        or else Amount_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Parent.Open (Parent_Id);
         if Pending_Transaction_Id = No_Id then
            Item.Create (Parent);
         else
            declare
               Source : IMO.Bank_Transactions.Bank_Transaction_Type;
            begin
               Source.Open (Pending_Transaction_Id);
               Item.Create (Parent, Source);
            end;
         end if;
      else
         Item.Open (Editor_Id);
         if Item.Get_Building_Id /= Parent_Id then
            Building_Field.Set_Error ("Änderung nicht erlaubt");
         end if;
         if Building_Field.Has_Error then
            return False;
         end if;
      end if;
      Item.Set_Number (Number_Field.Get_Text);
      Item.Set_Date (Date);
      Item.Set_Due_Date (Due_Date);
      Item.Set_Supplier (Supplier_Field.Get_Text);
      Item.Set_Amount (Amount);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Set_Allocatable (Allocatable_Field.Is_Checked);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Invoices.Invoice_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Rechnung",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Rechnungsnummer");
      Table.Add_Column ("Gebäude", 170);
      Table.Add_Column ("Rechnungsdatum", 125);
      Table.Add_Column ("Fällig am", 105);
      Table.Add_Column ("Lieferant", 145);
      Table.Add_Column ("Betrag (€)", 115);
      Table.Add_Column ("Info", 160);
      Table.Add_Column ("Umlagefähig", 115);
      Table.Add_Column ("Kontoumsatz", 110);
      Editor.Create (Parent, "Neue Rechnung", Perform'Access);
      Editor.Add_Selector (Building_Field, "Gebäude");
      Editor.Add_Field (Number_Field, "Rechnungsnummer");
      Editor.Add_Field (Date_Field, "Rechnungsdatum (JJJJ-MM-TT)");
      Editor.Add_Field (Due_Date_Field, "Fälligkeitsdatum (JJJJ-MM-TT)");
      Editor.Add_Field (Supplier_Field, "Lieferant");
      Editor.Add_Field (Amount_Field, "Betrag (€)");
      Editor.Add_Field (Info_Field, "Info");
      Editor.Add_Checkbox (Allocatable_Field, "Umlagefähig");
      Refresh;
   end Build;
end IMO.GUI.Invoices;
