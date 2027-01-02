with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Invoices;
with IMO.Buildings;
with IMO.Bank_Transactions;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Ada.Wide_Wide_Characters.Handling;
with Ada.Exceptions;
with NAT.GUI.Buttons;
with NAT.GUI.Dialogs;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with NAT.GUI.Selectors;
with NAT.GUI.Styles;
with NAT.GUI.Checkboxes;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Invoices is
   Items, Visible_Items : IMO.Invoices.Invoice_List_Type;
   Table_Card, Filter_Row, Building_Filter_Panel, Year_Filter_Panel : NAT.GUI.Panels.Panel_Type;
   Building_Filter_Label, Year_Filter_Label, Total_Label : NAT.GUI.Labels.Label_Type;
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);
   Building_Filter, Year_Filter : Filter_Type;
   Filter_Buildings : IMO.Buildings.Building_List_Type;
   package Year_Vectors is new Ada.Containers.Vectors (Positive, Ada.Calendar.Year_Number);
   Filter_Years : Year_Vectors.Vector;
   type Invoice_Table_Type is new IMO.GUI.Components.Table.Table_Type with null record;
   overriding procedure On_Column_Click (Item : in out Invoice_Table_Type; Column : Positive);
   Table : Invoice_Table_Type;
   Date_Column : constant Positive := 4;
   Supplier_Column : constant Positive := 6;
   Sort_Column : Positive := Date_Column;
   Ascending : Boolean := True;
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

   function Selected_Building_Id return Id_Type is
      Row : constant Natural := Building_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Buildings.Count then return No_Id; end if;
      return Filter_Buildings.Element (Positive (Row - 1)).Id;
   end Selected_Building_Id;

   function Invoice_Year (Date : Time_Type) return Ada.Calendar.Year_Number is
     (Ada.Calendar.Formatting.Year (Ada.Calendar.Time (Date), Time_Zone => 0));

   function Selected_Year return Natural is
      Row : constant Natural := Year_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Years.Last_Index then return 0; end if;
      return Filter_Years.Element (Positive (Row - 1));
   end Selected_Year;

   function Name_Key (Value : Unbounded_String) return Wide_Wide_String is
     (Ada.Wide_Wide_Characters.Handling.To_Lower
        (Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Decode (To_String (Value))));

   function Less (Left, Right : IMO.Invoices.Invoice_Record_Type) return Boolean is
   begin
      if Sort_Column = Supplier_Column then
         declare
            L : constant Wide_Wide_String := Name_Key (Left.Supplier);
            R : constant Wide_Wide_String := Name_Key (Right.Supplier);
         begin
            if L /= R then return L < R; end if;
         end;
      end if;
      return Left.Date < Right.Date or else
        (Left.Date = Right.Date and then Left.Id < Right.Id);
   end Less;

   function Before (Left, Right : IMO.Invoices.Invoice_Record_Type) return Boolean is
     (if Ascending then Less (Left, Right) else Less (Right, Left));
   package Sorting is new IMO.Invoices.Invoice_Vectors.Generic_Sorting ("<" => Before);

   function Header (Column : Positive) return String is
     ((if Column = Date_Column then "Rechnungsdatum" else "Lieferant") &
      (if Column = Sort_Column then (if Ascending then " ↑" else " ↓") else ""));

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
      Editor.Set_Title ("Neue Rechnung");
      Table.Select_Row (0);
      Number_Field.Set_Text ("");
      Date_Field.Set_Text ("");
      Due_Date_Field.Set_Text ("");
      Supplier_Field.Set_Text ("");
      Amount_Field.Set_Text ("");
      Info_Field.Set_Text ("");
      Allocatable_Field.Set_Checked (False);
      if Selected_Building_Id = No_Id then
         Building_Field.Select_Only_Item;
      else
         Building_Field.Set_Id (Selected_Building_Id);
      end if;
      Editor.Set_Status ("");
   end Reset_Form;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Visible_Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Invoices.Invoice_Record_Type :=
           Visible_Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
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

   procedure Render_Table (Select_Id : Id_Type := No_Id) is
      Selected : Natural := 0;
      Total : Amount_Type := 0.0;
   begin
      Sorting.Sort (IMO.Invoices.Invoice_Vectors.Vector (Visible_Items));
      Table.Clear;
      for Item of Visible_Items loop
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
         Total := Total + Item.Amount;
         if Item.Id = Select_Id then Selected := Table.Row_Count; end if;
      end loop;
      Table.Select_Row (Selected);
      Total_Label.Set_Text ("Gesamt: " & Amount_Image (Total) & " €");
   end Render_Table;

   overriding procedure On_Column_Click (Item : in out Invoice_Table_Type; Column : Positive) is
      pragma Unreferenced (Item);
      Previous : constant Positive := Sort_Column;
   begin
      if Column not in Date_Column | Supplier_Column then return; end if;
      if Column = Sort_Column then
         Ascending := not Ascending;
      else
         Sort_Column := Column;
         Ascending := True;
         Table.Set_Column_Title (Previous, Header (Previous));
      end if;
      Table.Set_Column_Title (Column, Header (Column));
      -- Keep the selected invoice identity and unsaved editor values when sorting.
      Render_Table (Editor_Id);
   end On_Column_Click;

   procedure Refresh_Table is
      Building_Id : constant Id_Type := Selected_Building_Id;
      Year : constant Natural := Selected_Year;
   begin
      Visible_Items.Clear;
      for Item of Items loop
         if (Building_Id = No_Id or else Item.Building_Id = Building_Id)
           and then (Year = 0 or else Invoice_Year (Item.Date) = Year)
         then
            Visible_Items.Append (Item);
         end if;
      end loop;
      Render_Table;
      Reset_Form;
   end Refresh_Table;

   overriding procedure On_Change (Item : in out Filter_Type) is
      pragma Unreferenced (Item);
   begin
      Refresh_Table;
   end On_Change;

   procedure Refresh is
      Previous_Id : constant Id_Type := Selected_Building_Id;
      Previous_Year : constant Natural := Selected_Year;
      Building_Row, Year_Row : Positive := 1;
      Present : array (Ada.Calendar.Year_Number) of Boolean := (others => False);
      New_Items : IMO.Invoices.Invoice_List_Type;
   begin
      New_Items.Load;
      Filter_Buildings.Load;
      Items := New_Items;
      Building_Field.Clear;
      Building_Filter.Clear;
      Building_Filter.Add_Item ("Alle");
      for I in Filter_Buildings.First_Index .. Filter_Buildings.Last_Index loop
         declare
            Item : constant IMO.Buildings.Building_Record_Type := Filter_Buildings.Element (I);
            Caption : constant String := To_String (Item.Name) & " (#" & Image (Item.Id) & ")";
         begin
            Building_Field.Add_Item (Item.Id, Caption);
            Building_Filter.Add_Item (Caption);
            if Item.Id = Previous_Id then Building_Row := I + 1; end if;
         end;
      end loop;
      Building_Filter.Set_Selected (Building_Row);
      for Item of Items loop Present (Invoice_Year (Item.Date)) := True; end loop;
      -- Keep the selected year even after its last invoice has been deleted.
      if Previous_Year in Ada.Calendar.Year_Number then Present (Previous_Year) := True; end if;
      Year_Filter.Clear;
      Filter_Years.Clear;
      Year_Filter.Add_Item ("Alle");
      for Year in reverse Ada.Calendar.Year_Number loop
         if Present (Year) then
            Filter_Years.Append (Year);
            Year_Filter.Add_Item (Image (Year));
            if Year = Previous_Year then Year_Row := Filter_Years.Last_Index + 1; end if;
         end if;
      end loop;
      Year_Filter.Set_Selected (Year_Row);
      Refresh_Table;
   end Refresh;

   -- Both the invoice page and the bank dialog use the same validation
   -- and persistence path. The source is set only for a newly created invoice.
   function Save_Invoice
     (Building_Field : in out Selector_Field_Type;
      Number_Field, Date_Field, Due_Date_Field, Supplier_Field,
      Amount_Field, Info_Field : in out Entry_Field_Type;
      Allocatable_Field : NAT.GUI.Checkboxes.Checkbox_Type;
      Editor_Id : Id_Type := No_Id;
      Source_Id : Id_Type := No_Id) return Boolean is
      Item : IMO.Invoices.Invoice_Type;
      Parent : IMO.Buildings.Building_Type;
      Parent_Id : constant Id_Type := Building_Field.Get_Id;
      Date, Due_Date : Time_Type := No_Time;
      Previous_Date, Previous_Due_Date : Time_Type := No_Time;
      Amount : Amount_Type := 0.0;
   begin
      Building_Field.Clear_Error;
      Number_Field.Clear_Error;
      Date_Field.Clear_Error;
      Due_Date_Field.Clear_Error;
      Supplier_Field.Clear_Error;
      Amount_Field.Clear_Error;
      Info_Field.Clear_Error;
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
         if Source_Id = No_Id then
            Item.Create (Parent);
         else
            declare
               Source : IMO.Bank_Transactions.Bank_Transaction_Type;
            begin
               Source.Open (Source_Id);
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
   end Save_Invoice;

   function Save_Entity return Boolean is
   begin
      Editor.Set_Status ("");
      return Save_Invoice
        (Building_Field, Number_Field, Date_Field, Due_Date_Field,
         Supplier_Field, Amount_Field, Info_Field, Allocatable_Field, Editor_Id);
   end Save_Entity;

   function Create_From_Bank_Transaction
     (Parent : in out NAT.GUI.Windows.Window_Type'Class;
      Transaction : IMO.Bank_Transactions.Bank_Transaction_Record_Type)
      return Boolean is
      use NAT.GUI.Dialogs;
      Dialog : Dialog_Type;
      Body_Panel, Fields, Actions, Spacer : NAT.GUI.Panels.Panel_Type;
      Building : Selector_Field_Type;
      Number, Invoice_Date, Due_Date, Supplier, Amount, Info : Entry_Field_Type;
      Allocatable : NAT.GUI.Checkboxes.Checkbox_Type;
      Status : NAT.GUI.Labels.Label_Type;
      Buildings : IMO.Buildings.Building_List_Type;

      type Save_Button_Type is new NAT.GUI.Buttons.Button_Type with null record;
      overriding procedure On_Click (Item : in out Save_Button_Type);
      type Cancel_Button_Type is new NAT.GUI.Buttons.Button_Type with null record;
      overriding procedure On_Click (Item : in out Cancel_Button_Type);
      Save_Button : Save_Button_Type;
      Cancel_Button : Cancel_Button_Type;

      overriding procedure On_Click (Item : in out Save_Button_Type) is
         pragma Unreferenced (Item);
      begin
         Status.Set_Text ("");
         if Save_Invoice
           (Building, Number, Invoice_Date, Due_Date, Supplier, Amount, Info,
            Allocatable, Source_Id => Transaction.Id)
         then
            Dialog.End_Modal (Accepted);
         else
            Status.Set_Text ("Bitte die markierten Felder prüfen.");
         end if;
      exception
         when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
            Status.Set_Text (Ada.Exceptions.Exception_Message (E));
         when Constraint_Error =>
            Status.Set_Text ("Bitte gültige Eingabewerte verwenden.");
      end On_Click;

      overriding procedure On_Click (Item : in out Cancel_Button_Type) is
         pragma Unreferenced (Item);
      begin
         Dialog.End_Modal (Cancelled);
      end On_Click;
   begin
      Buildings.Load;
      Dialog.Create (Parent,
        "Neue Rechnung aus Kontoumsatz #" & Image (Transaction.Id), 640, 480);
      Body_Panel.Create (Dialog);
      Body_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 12);
      Fields.Create (Body_Panel, Expand => False);
      Fields.Set_Expansion (Horizontal => True, Vertical => False);
      Fields.Set_Layout (NAT.GUI.Layout.Grid, Padding => 0, Spacing => 10, Columns => 2);

      Building.Create (Fields, "Gebäude");
      for Item of Buildings loop
         Building.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Building.Select_Only_Item;
      Number.Create (Fields, "Rechnungsnummer");
      Invoice_Date.Create (Fields, "Rechnungsdatum (JJJJ-MM-TT)");
      Due_Date.Create (Fields, "Fälligkeitsdatum (JJJJ-MM-TT)");
      Supplier.Create (Fields, "Lieferant");
      Amount.Create (Fields, "Betrag (€)");
      Info.Create (Fields, "Info");
      Allocatable.Create (Fields, "Umlagefähig");
      Invoice_Date.Set_Text (Date_Image (Transaction.Booking_Date));
      Supplier.Set_Text (To_String (Transaction.Counterparty_Name));
      Amount.Set_Text (Amount_Image (-Transaction.Amount));
      Info.Set_Text (To_String (Transaction.Purpose));

      Status.Create (Body_Panel,
        "Gebäude und Rechnungsnummer ergänzen; Rechnungsdatum prüfen.");
      Style_Label (Status, Muted);
      Actions.Create (Body_Panel, Expand => False);
      Actions.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Spacer.Create (Actions);
      Cancel_Button.Create (Actions, "Abbrechen");
      Save_Button.Create (Actions, "Speichern");
      Save_Button.Set_Background ((41, 90, 130));
      Save_Button.Set_Foreground (White);
      Save_Button.Set_Font_Weight (NAT.GUI.Styles.Bold);
      return Dialog.Show_Modal = Accepted;
   end Create_From_Bank_Transaction;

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
      Table_Card.Create (Parent);
      Table_Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Table_Card);
      Filter_Row.Create (Table_Card, Expand => False);
      Filter_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Building_Filter_Panel.Create (Filter_Row, Expand => False);
      Building_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Spacing => 3);
      Building_Filter_Label.Create (Building_Filter_Panel, "Gebäude");
      Style_Label (Building_Filter_Label, Muted);
      Building_Filter.Create (Building_Filter_Panel);
      Building_Filter.Set_Minimum_Size (240);
      Year_Filter_Panel.Create (Filter_Row, Expand => False);
      Year_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Spacing => 3);
      Year_Filter_Label.Create (Year_Filter_Panel, "Jahr");
      Style_Label (Year_Filter_Label, Muted);
      Year_Filter.Create (Year_Filter_Panel);
      Year_Filter.Set_Minimum_Size (100);
      Total_Label.Create (Filter_Row, "Gesamt: 0,00 €");
      Total_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Total_Label.Set_Text_Alignment (NAT.GUI.Styles.Right);
      Total_Label.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Total_Label.Set_Foreground (Navy);
      Table.Create (Table_Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Rechnungsnummer", 140);
      Table.Add_Column ("Gebäude", 170);
      Table.Add_Column (Header (Date_Column), 145, Clickable => True);
      Table.Add_Column ("Fällig am", 105);
      Table.Add_Column (Header (Supplier_Column), 145, Clickable => True);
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
