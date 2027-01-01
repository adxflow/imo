with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Bank_Accounts;
with IMO.Bank_Transactions; use IMO.Bank_Transactions;
with NAT.GUI.Layout;
with NAT.GUI.Labels;
with NAT.GUI.Selectors;
with NAT.GUI.Tables;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Bank_Transactions is
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);
   Card, Filter_Row, Account_Panel, Year_Panel : NAT.GUI.Panels.Panel_Type;
   Account_Label, Year_Label, Status : NAT.GUI.Labels.Label_Type;
   Account_Filter, Year_Filter : Filter_Type;
   Table : NAT.GUI.Tables.Table_Type;
   Accounts : IMO.Bank_Accounts.Bank_Account_List_Type;
   Items : Bank_Transaction_List_Type;
   package Year_Vectors is new Ada.Containers.Vectors (Positive, Ada.Calendar.Year_Number);
   Years : Year_Vectors.Vector;

   function Newer (Left, Right : Bank_Transaction_Record_Type) return Boolean is
     (Left.Booking_Date > Right.Booking_Date or else
       (Left.Booking_Date = Right.Booking_Date and then Left.Id > Right.Id));
   package Sorting is new Bank_Transaction_Vectors.Generic_Sorting ("<" => Newer);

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

   procedure Refresh_Table is
      Account_Id : constant Id_Type := Selected_Account;
      Filter_Year : constant Natural := Selected_Year;
      Count : Natural := 0;
   begin
      Table.Clear;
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
            Count := Count + 1;
         end if;
      end loop;
      Status.Set_Text (Image (Count) & " Kontoumsätze");
   end Refresh_Table;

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
      Sorting.Sort (Bank_Transaction_Vectors.Vector (Items));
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

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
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
      Table.Create (Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Bankkonto", 120);
      Table.Add_Column ("Buchungstag", 120);
      Table.Add_Column ("Zahlungspartner", 180);
      Table.Add_Column ("Verwendungszweck", 280);
      Table.Add_Column ("Betrag", 100);
      Table.Add_Column ("Währung", 80);
      Table.Add_Column ("Wertstellung", 120);
      Table.Add_Column ("Buchungstext", 180);
      Table.Add_Column ("Kontonummer / IBAN", 240);
      Table.Add_Column ("BIC", 120);
      Table.Add_Column ("Gläubiger-ID", 180);
      Table.Add_Column ("Mandatsreferenz", 180);
      Table.Add_Column ("Kundenreferenz", 180);
      Table.Add_Column ("Gebucht", 80);
      Status.Create (Card, "");
      Style_Label (Status, Muted);
      Refresh;
   end Build;
end IMO.GUI.Bank_Transactions;
