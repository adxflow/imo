with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Ordered_Maps;
with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Ada.Wide_Wide_Characters.Handling;
with IMO.Types; use IMO.Types;
with IMO.Bank_Accounts;
with IMO.Bank_Transactions; use IMO.Bank_Transactions;
with IMO.Payments;
with IMO.Invoices;
with NAT.GUI.Layout;
with NAT.GUI.Styles;
with NAT.GUI.Buttons;
with NAT.GUI.Labels;
with NAT.GUI.Selectors;
with NAT.GUI.Entries;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Dialog;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Bank_Transactions is
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);
   Card, Filter_Row, Account_Panel, Year_Panel : NAT.GUI.Panels.Panel_Type;
   Account_Label, Year_Label, Total_Label, Status, Delete_Status : NAT.GUI.Labels.Label_Type;
   type Delete_All_Button_Type is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Delete_All_Button_Type);
   Delete_Row : NAT.GUI.Panels.Panel_Type;
   Delete_All_Button : Delete_All_Button_Type;
   Account_Filter, Year_Filter : Filter_Type;
   type Bank_Table_Type is new IMO.GUI.Components.Table.Table_Type with null record;
   overriding procedure On_Column_Click (Item : in out Bank_Table_Type; Column : Positive);
   Table : Bank_Table_Type;
   Sort_Column : Positive := 3;
   Ascending : Boolean := True;
   Copy_Row, Copy_Selector_Panel, Copy_Value_Panel : NAT.GUI.Panels.Panel_Type;
   Copy_Label, Copy_Value_Label : NAT.GUI.Labels.Label_Type;
   type Copy_Selector_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Copy_Selector_Type);
   Copy_Selector : Copy_Selector_Type;
   Copy_Value : NAT.GUI.Entries.Entry_Type;
   type Column_Descriptor is record
      Caption : Unbounded_String;
      Width : Positive;
   end record;
   Columns : constant array (Positive range 1 .. 15) of Column_Descriptor :=
     ((Text ("ID"), 55),
      (Text ("Bankkonto"), 120),
      (Text ("Buchungstag"), 120),
      (Text ("Zahlungspartner"), 180),
      (Text ("Verwendungszweck"), 280),
      (Text ("Betrag"), 100),
      (Text ("Währung"), 80),
      (Text ("Wertstellung"), 120),
      (Text ("Buchungstext"), 180),
      (Text ("Kontonummer / IBAN"), 240),
      (Text ("BIC"), 120),
      (Text ("Gläubiger-ID"), 180),
      (Text ("Mandatsreferenz"), 180),
      (Text ("Kundenreferenz"), 180),
      (Text ("Gebucht"), 80));
   Accounts : IMO.Bank_Accounts.Bank_Account_List_Type;
   Items, Visible_Items : Bank_Transaction_List_Type;
   package Year_Vectors is new Ada.Containers.Vectors (Positive, Ada.Calendar.Year_Number);
   Years : Year_Vectors.Vector;

   function Sortable (Column : Positive) return Boolean is
     (Column in 1 | 3 | 4 | 6 | 8);

   function Name_Key (Value : Unbounded_String) return Wide_Wide_String is
     (Ada.Wide_Wide_Characters.Handling.To_Lower
        (Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Decode (To_String (Value))));

   -- Compare domain values, never localized display strings. Booking date
   -- and ID give a deterministic order for equal names/amounts/value dates.
   function Less (Left, Right : Bank_Transaction_Record_Type) return Boolean is
   begin
      case Sort_Column is
         when 1 => return Left.Id < Right.Id;
         when 4 =>
            declare
               L : constant Wide_Wide_String := Name_Key (Left.Counterparty_Name);
               R : constant Wide_Wide_String := Name_Key (Right.Counterparty_Name);
            begin
               if L /= R then return L < R; end if;
            end;
         when 6 =>
            if Left.Amount /= Right.Amount then return Left.Amount < Right.Amount; end if;
         when 8 =>
            if Left.Value_Date /= Right.Value_Date then return Left.Value_Date < Right.Value_Date; end if;
         when others => null; -- booking date
      end case;
      return Left.Booking_Date < Right.Booking_Date or else
        (Left.Booking_Date = Right.Booking_Date and then Left.Id < Right.Id);
   end Less;

   function Before (Left, Right : Bank_Transaction_Record_Type) return Boolean is
     (if Ascending then Less (Left, Right) else Less (Right, Left));
   package Sorting is new Bank_Transaction_Vectors.Generic_Sorting ("<" => Before);

   function Header (Column : Positive) return String is
     (To_String (Columns (Column).Caption) &
        (if Column = Sort_Column then (if Ascending then " ↑" else " ↓") else ""));

   function Selected_Account return Id_Type is
      Row : constant Natural := Account_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Accounts.Count then return No_Id; end if;
      return Accounts.Element (Positive (Row - 1)).Id;
   end Selected_Account;

   function Year (Value : Time_Type) return Ada.Calendar.Year_Number is
     (Ada.Calendar.Formatting.Year (Ada.Calendar.Time (Value), Time_Zone => 0));

   function Selected_Year return Natural is
      Row : constant Natural := Year_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Years.Last_Index then return 0; end if;
      return Years.Element (Positive (Row - 1));
   end Selected_Year;

   function Account_Name (Id : Id_Type) return Unbounded_String is
   begin
      for Account of Accounts loop
         if Account.Id = Id then return Account.Name; end if;
      end loop;
      return Text (Image (Id));
   end Account_Name;

   procedure Update_Copy_Value is
      Row : constant Natural := Table.Selected_Row;
      Column : constant Natural := Copy_Selector.Get_Selected;
   begin
      if Row = 0 or else Row > Table.Row_Count or else Column = 0 or else Column > Table.Column_Count then
         Copy_Value.Set_Text ("");
      else
         -- This is a detached, selectable copy of the exact table cell.
         -- Editing the entry never changes the table or stored transaction.
         Copy_Value.Set_Text (Table.Get_Cell (Positive (Row), Positive (Column)));
      end if;
   end Update_Copy_Value;

   overriding procedure On_Change (Item : in out Copy_Selector_Type) is
      pragma Unreferenced (Item);
   begin
      Update_Copy_Value;
   end On_Change;

   -- Apply persisted links to the rows already displayed, in their current
   -- order. Use after creating a payment or invoice (which only adds a link), or after
   -- rebuilding the table when links may also have been removed.
   procedure Update_Link_Markings is
      package Transaction_Id_Sets is new Ada.Containers.Ordered_Sets (Id_Type);
      Linked, Invoice_Links : Transaction_Id_Sets.Set;
      Payments : IMO.Payments.Payment_List_Type;
      Invoices : IMO.Invoices.Invoice_List_Type;
      Assigned_Count, Invoice_Count : Natural := 0;
   begin
      -- Only an actual persisted link marks a transaction.
      Payments.Load;
      for Payment of Payments loop
         if Payment.Bank_Transaction_Id /= No_Id then
            Linked.Include (Payment.Bank_Transaction_Id);
         end if;
      end loop;
      Invoices.Load;
      for Invoice of Invoices loop
         if Invoice.Bank_Transaction_Id /= No_Id then
            Invoice_Links.Include (Invoice.Bank_Transaction_Id);
         end if;
      end loop;
      for Row in Visible_Items.First_Index .. Visible_Items.Last_Index loop
         declare
            Id : constant Id_Type := Visible_Items.Element (Row).Id;
         begin
            if Invoice_Links.Contains (Id) then
               Table.Set_Row_Background (Row, (224, 194, 158));
               Invoice_Count := Invoice_Count + 1;
            elsif Linked.Contains (Id) then
               Table.Set_Row_Background (Row, (255, 242, 170));
               Assigned_Count := Assigned_Count + 1;
            end if;
         end;
      end loop;
      Status.Set_Text (Image (Visible_Items.Count) & " Kontoumsätze – " & Image (Assigned_Count) &
                       " zugeordnet (gelb) – " & Image (Invoice_Count) &
                       (if Invoice_Count = 1 then " Rechnung (braun)" else " Rechnungen (braun)"));
   end Update_Link_Markings;

   procedure Assignment_Saved is
   begin
      -- No bank data changed. Do not clear, reload or re-sort the table.
      -- Deselect the saved row so the linked background color is visible.
      Update_Link_Markings;
      Table.Select_Row (0);
      Delete_Status.Set_Text ("");
      Update_Copy_Value;
   end Assignment_Saved;

   procedure Update_Total is
      package Currency_Totals is new Ada.Containers.Ordered_Maps
        (Key_Type => Unbounded_String, Element_Type => Amount_Type);
      Totals : Currency_Totals.Map;
      Caption : Unbounded_String := To_Unbounded_String ("Gesamt: ");
      Account_Id : constant Id_Type := Selected_Account;
      Currency : Unbounded_String := To_Unbounded_String ("EUR");
      First : Boolean := True;

      function Total_Image (Amount : Amount_Type; Code : Unbounded_String) return String is
        (Money_Image (Amount) & " " & (if Code = "EUR" then "€" else To_String (Code)));
   begin
      -- Sum signed amounts exactly, but never combine different currencies.
      for Item of Visible_Items loop
         if Totals.Contains (Item.Currency) then
            Totals.Replace (Item.Currency, Totals.Element (Item.Currency) + Item.Amount);
         else
            Totals.Insert (Item.Currency, Item.Amount);
         end if;
      end loop;
      if Totals.Is_Empty then
         for Account of Accounts loop
            if Account.Id = Account_Id then
               Currency := Account.Currency;
               exit;
            end if;
         end loop;
         Append (Caption, Total_Image (0.0, Currency));
      else
         for Cursor in Totals.Iterate loop
            if not First then Append (Caption, " | "); end if;
            Append (Caption, Total_Image
              (Currency_Totals.Element (Cursor), Currency_Totals.Key (Cursor)));
            First := False;
         end loop;
      end if;
      Total_Label.Set_Text (To_String (Caption));
   end Update_Total;

   procedure Refresh_Table is
      Account_Id : constant Id_Type := Selected_Account;
      Filter_Year : constant Natural := Selected_Year;
   begin
      Sorting.Sort (Bank_Transaction_Vectors.Vector (Items));
      Table.Clear;
      Visible_Items.Clear;
      for Item of Items loop
         if (Account_Id = No_Id or else Item.Bank_Account_Id = Account_Id)
           and then (Filter_Year = 0 or else Year (Item.Booking_Date) = Filter_Year)
         then
            Table.Add_Row ((Text (Image (Item.Id)), Account_Name (Item.Bank_Account_Id),
                            Text (Date_Image (Item.Booking_Date)), Item.Counterparty_Name,
                            Item.Purpose, Text (Money_Image (Item.Amount)), Item.Currency,
                            Text (Date_Image (Item.Value_Date)), Item.Booking_Text,
                            Item.Counterparty_IBAN, Item.Counterparty_BIC, Item.Creditor_Id,
                            Item.Mandate_Reference, Item.End_To_End_Reference,
                            Text (if Item.Booked then "Ja" else "Nein")));
            Visible_Items.Append (Item);
         end if;
      end loop;
      Update_Total;
      Update_Link_Markings;
      Delete_Status.Set_Text ("");
      Update_Copy_Value;
   end Refresh_Table;

   overriding procedure On_Column_Click (Item : in out Bank_Table_Type; Column : Positive) is
      pragma Unreferenced (Item);
      Previous : constant Positive := Sort_Column;
   begin
      if not Sortable (Column) then return; end if;
      if Column = Sort_Column then
         Ascending := not Ascending;
      else
         Sort_Column := Column;
         Ascending := True;
         Table.Set_Column_Title (Previous, Header (Previous));
      end if;
      Table.Set_Column_Title (Column, Header (Column));
      Refresh_Table;
   end On_Column_Click;

   overriding procedure On_Change (Item : in out Filter_Type) is
      pragma Unreferenced (Item);
   begin
      Refresh_Table;
   end On_Change;

   procedure Refresh is
      Previous_Id : constant Id_Type := Selected_Account;
      Previous_Year : constant Natural := Selected_Year;
      Account_Row, Year_Row : Positive := 1;
      Present : array (Ada.Calendar.Year_Number) of Boolean := (others => False);
   begin
      Accounts.Load;
      Items.Load;
      Account_Filter.Clear;
      Account_Filter.Add_Item ("Alle");
      for I in Accounts.First_Index .. Accounts.Last_Index loop
         Account_Filter.Add_Item (To_String (Accounts.Element (I).Name));
         if Accounts.Element (I).Id = Previous_Id then Account_Row := I + 1; end if;
      end loop;
      Account_Filter.Set_Selected (Account_Row);
      Year_Filter.Clear;
      Years.Clear;
      Year_Filter.Add_Item ("Alle");
      for Item of Items loop Present (Year (Item.Booking_Date)) := True; end loop;
      for Y in reverse Ada.Calendar.Year_Number loop
         if Present (Y) then
            Years.Append (Y);
            Year_Filter.Add_Item (Image (Y));
            if Y = Previous_Year then Year_Row := Years.Last_Index + 1; end if;
         end if;
      end loop;
      Year_Filter.Set_Selected (Year_Row);
      Refresh_Table;
   end Refresh;

   function Selected_Source (For_Payment : Boolean) return Bank_Transaction_Record_Type is
      Row : constant Natural := Table.Selected_Row;
      Invoices : IMO.Invoices.Invoice_List_Type;
      Payments : IMO.Payments.Payment_List_Type;
   begin
      if Row = 0 or else Row > Visible_Items.Count then
         raise Data_Error with "Bitte zuerst einen Kontoumsatz auswählen.";
      end if;
      declare
         Tx : constant Bank_Transaction_Record_Type := Visible_Items.Element (Positive (Row));
      begin
         if not Tx.Booked or else To_String (Tx.Currency) /= "EUR"
           or else (if For_Payment then Tx.Amount <= 0.0 else Tx.Amount >= 0.0)
         then
            raise Data_Error with
              (if For_Payment then "Bitte eine gebuchte EUR-Einnahme auswählen."
               else "Bitte eine gebuchte EUR-Ausgabe auswählen.");
         end if;
         Invoices.Load;
         for Invoice of Invoices loop
            if Invoice.Bank_Transaction_Id = Tx.Id then
               raise Data_Error with "Dem Umsatz ist bereits eine Rechnung zugeordnet.";
            end if;
         end loop;
         Payments.Load;
         for Payment of Payments loop
            if Payment.Bank_Transaction_Id = Tx.Id then
               raise Data_Error with "Dem Umsatz ist bereits eine Zahlung zugeordnet.";
            end if;
         end loop;
         return Tx;
      end;
   end Selected_Source;

   function Selected_Invoice_Source return Bank_Transaction_Record_Type is
     (Selected_Source (For_Payment => False));

   function Selected_Payment_Source return Bank_Transaction_Record_Type is
     (Selected_Source (For_Payment => True));

   procedure Show_Assignment_Error (Message : String) is
   begin
      Delete_Status.Set_Foreground ((180, 35, 35));
      Delete_Status.Set_Text (Message);
   end Show_Assignment_Error;

   overriding procedure On_Click (Item : in out Delete_All_Button_Type) is
      pragma Unreferenced (Item);
      All_Items : Bank_Transaction_List_Type;
   begin
      Delete_Status.Set_Text ("");
      All_Items.Load;
      if All_Items.Is_Empty then
         Delete_Status.Set_Foreground (Muted);
         Delete_Status.Set_Text ("Keine Kontoumsätze vorhanden.");
         return;
      end if;
      if not IMO.GUI.Components.Dialog.Confirm_Delete
        ("Alle " & Image (All_Items.Count) & " Kontoumsätze wirklich löschen? " &
         "Dies betrifft alle Bankkonten und Jahre, unabhängig von den Filtern. " &
         "Bankkonten, Zahlungen und Rechnungen bleiben erhalten; ihre Umsatzverknüpfungen werden entfernt.")
      then
         return;
      end if;
      Delete_Bank_Transactions (All_Items);
      Refresh;
      Delete_Status.Set_Foreground (Green);
      Delete_Status.Set_Text (Image (All_Items.Count) & " Kontoumsätze gelöscht. Zahlungen und Rechnungen bleiben erhalten.");
   exception
      when E : others =>
         Delete_Status.Set_Foreground ((180, 35, 35));
         Delete_Status.Set_Text (Ada.Exceptions.Exception_Message (E));
   end On_Click;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type;
                    New_Invoice_Button, New_Payment_Button : in out NAT.GUI.Buttons.Button_Type'Class) is
   begin
      Card.Create (Parent);
      Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Card);
      Filter_Row.Create (Card, Expand => False);
      Filter_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Account_Panel.Create (Filter_Row, Expand => False);
      Account_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Spacing => 3);
      Account_Label.Create (Account_Panel, "Bankkonto");
      Style_Label (Account_Label, Muted);
      Account_Filter.Create (Account_Panel);
      Account_Filter.Set_Minimum_Size (240);
      Year_Panel.Create (Filter_Row, Expand => False);
      Year_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Spacing => 3);
      Year_Label.Create (Year_Panel, "Jahr");
      Style_Label (Year_Label, Muted);
      Year_Filter.Create (Year_Panel);
      Year_Filter.Set_Minimum_Size (100);
      Total_Label.Create (Filter_Row, "Gesamt: 0,00 €");
      Total_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Total_Label.Set_Text_Alignment (NAT.GUI.Styles.Right);
      Total_Label.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Total_Label.Set_Foreground (Navy);
      Table.Set_Handler (Update_Copy_Value'Access);
      Table.Create (Card);
      Style_Table (Table);
      -- Preserve the last sort column and direction when reopening the page.
      for I in Columns'Range loop
         Table.Add_Column (Header (I), Columns (I).Width, Clickable => Sortable (I));
      end loop;

      Copy_Row.Create (Card, Expand => False);
      Copy_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Copy_Selector_Panel.Create (Copy_Row, Expand => False);
      Copy_Selector_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Copy_Label.Create (Copy_Selector_Panel, "Feld zum Kopieren");
      Style_Label (Copy_Label, Muted);
      Copy_Selector.Create (Copy_Selector_Panel);
      Copy_Selector.Set_Minimum_Size (200);
      for Column of Columns loop
         Copy_Selector.Add_Item (To_String (Column.Caption));
      end loop;
      Copy_Selector.Set_Selected (10); -- Counterparty IBAN
      Copy_Value_Panel.Create (Copy_Row);
      Copy_Value_Panel.Set_Expansion (Horizontal => True, Vertical => False);
      Copy_Value_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Copy_Value_Label.Create (Copy_Value_Panel, "Zellwert (markieren und Strg+C)");
      Style_Label (Copy_Value_Label, Muted);
      Copy_Value.Create (Copy_Value_Panel);
      Copy_Value.Set_Expansion (Horizontal => True, Vertical => False);
      Delete_Row.Create (Card, Expand => False);
      Delete_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      New_Payment_Button.Create (Delete_Row, "Neue Zahlung erstellen");
      New_Payment_Button.Set_Expansion (Horizontal => False, Vertical => False);
      New_Payment_Button.Set_Background ((41, 90, 130));
      New_Payment_Button.Set_Foreground (White);
      New_Invoice_Button.Create (Delete_Row, "Neue Rechnung erstellen");
      New_Invoice_Button.Set_Expansion (Horizontal => False, Vertical => False);
      New_Invoice_Button.Set_Background ((41, 90, 130));
      New_Invoice_Button.Set_Foreground (White);
      Delete_All_Button.Create (Delete_Row, "Alle löschen");
      Delete_All_Button.Set_Expansion (Horizontal => False, Vertical => False);
      Delete_All_Button.Set_Background ((180, 35, 35));
      Delete_All_Button.Set_Foreground (White);
      Status.Create (Delete_Row, "");
      Style_Label (Status, Muted);
      Delete_Status.Create (Card, "");
      Style_Label (Delete_Status, Muted);
      Refresh;
   end Build;
end IMO.GUI.Bank_Transactions;
