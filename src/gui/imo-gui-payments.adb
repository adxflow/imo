with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with Ada.Exceptions;
with NAT.GUI.Buttons;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with NAT.GUI.Selectors;
with NAT.GUI.Styles;
with IMO.Payments;
with IMO.Leases;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Lease_Selector;
with IMO.GUI.Components.Dialog;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Payments is
   Items : IMO.Payments.Payment_List_Type;
   Table_Card, Assignment_Row : NAT.GUI.Panels.Panel_Type;
   Filter_Row, Lease_Filter_Panel, Year_Filter_Panel : NAT.GUI.Panels.Panel_Type;
   Filter_Label, Year_Label, Count_Label : NAT.GUI.Labels.Label_Type;
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);
   Lease_Filter, Year_Filter : Filter_Type;
   Filter_Leases : IMO.Leases.Lease_List_Type;
   package Year_Vectors is new Ada.Containers.Vectors (Positive, Ada.Calendar.Year_Number);
   Filter_Years : Year_Vectors.Vector;
   type Delete_All_Button_Type is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Delete_All_Button_Type);
   Delete_All_Button : Delete_All_Button_Type;
   Action_Status : NAT.GUI.Labels.Label_Type;
   type Assignment_Button_Type is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Assignment_Button_Type);
   Assignment_Button : Assignment_Button_Type;
   type Payment_Table_Type is new IMO.GUI.Components.Table.Table_Type with null record;
   overriding procedure On_Column_Click (Item : in out Payment_Table_Type; Column : Positive);
   Table : Payment_Table_Type;
   Date_Column : constant Positive := 3;
   Ascending : Boolean := True;
   Editor : Editor_Type;
   Lease_Field : Selector_Field_Type;
   Date_Field : Entry_Field_Type;
   Amount_Field : Entry_Field_Type;
   Reference_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   function Selected_Lease_Id return Id_Type is
      Row : constant Natural := Lease_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Leases.Count then return No_Id; end if;
      return Filter_Leases.Element (Positive (Row - 1)).Id;
   end Selected_Lease_Id;

   function Payment_Year (Date : Time_Type) return Ada.Calendar.Year_Number is
     (Ada.Calendar.Formatting.Year (Ada.Calendar.Time (Date), Time_Zone => 0));

   function Selected_Year return Natural is
      Row : constant Natural := Year_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Years.Last_Index then return 0; end if;
      return Filter_Years.Element (Positive (Row - 1));
   end Selected_Year;

   function Before (Left, Right : IMO.Payments.Payment_Record_Type) return Boolean is
     (if Left.Date = Right.Date then
         (if Ascending then Left.Id < Right.Id else Left.Id > Right.Id)
      else
         (if Ascending then Left.Date < Right.Date else Left.Date > Right.Date));
   package Sorting is new IMO.Payments.Payment_Vectors.Generic_Sorting ("<" => Before);

   function Date_Header return String is
     ("Datum" & (if Ascending then " ↑" else " ↓"));

   function Payment_Count (Count : Natural) return String is
     (Image (Count) & (if Count = 1 then " Zahlung" else " Zahlungen"));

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
      if Selected_Lease_Id = No_Id then
         Lease_Field.Select_Only_Item;
      else
         Lease_Field.Set_Id (Selected_Lease_Id);
      end if;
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

   procedure Render_Table (Select_Id : Id_Type := No_Id) is
      Selected : Natural := 0;
   begin
      Sorting.Sort (IMO.Payments.Payment_Vectors.Vector (Items));
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Lease_Field.Get_Caption (Item.Lease_Id)),
                         Text (Date_Image (Item.Date)),
                         Text (Money_Image (Item.Amount)),
                         Item.Reference,
                         Item.Info,
                         Text (if Item.Bank_Transaction_Id = No_Id then "" else Image (Item.Bank_Transaction_Id))));
         if Item.Id = Select_Id then Selected := Table.Row_Count; end if;
      end loop;
      Table.Select_Row (Selected);
   end Render_Table;

   overriding procedure On_Column_Click (Item : in out Payment_Table_Type; Column : Positive) is
      pragma Unreferenced (Item);
   begin
      if Column /= Date_Column then return; end if;
      Ascending := not Ascending;
      Table.Set_Column_Title (Date_Column, Date_Header);
      -- Reorder the same snapshot, keeping the editor and its unsaved values.
      Render_Table (Editor_Id);
   end On_Column_Click;

   procedure Refresh_Table is
      Lease_Id : constant Id_Type := Selected_Lease_Id;
      Year : constant Natural := Selected_Year;
      All_Items : IMO.Payments.Payment_List_Type;
   begin
      All_Items.Load;
      Items.Clear;
      for Item of All_Items loop
         if (Lease_Id = No_Id or else Item.Lease_Id = Lease_Id)
           and then (Year = 0 or else Payment_Year (Item.Date) = Year)
         then
            Items.Append (Item);
         end if;
      end loop;
      Render_Table;
      Reset_Form;
      Count_Label.Set_Text (Payment_Count (Items.Count));
      Action_Status.Set_Text ("");
   end Refresh_Table;

   overriding procedure On_Change (Item : in out Filter_Type) is
      pragma Unreferenced (Item);
   begin
      Refresh_Table;
   end On_Change;

   procedure Refresh is
      Previous_Id : constant Id_Type := Selected_Lease_Id;
      Previous_Year : constant Natural := Selected_Year;
      Lease_Row, Year_Row : Positive := 1;
      All_Items : IMO.Payments.Payment_List_Type;
      Present : array (Ada.Calendar.Year_Number) of Boolean := (others => False);
   begin
      IMO.GUI.Components.Lease_Selector.Load (Lease_Field);
      Filter_Leases.Load;
      Lease_Filter.Clear;
      Lease_Filter.Add_Item ("Alle");
      for I in Filter_Leases.First_Index .. Filter_Leases.Last_Index loop
         declare
            Id : constant Id_Type := Filter_Leases.Element (I).Id;
         begin
            Lease_Filter.Add_Item (Lease_Field.Get_Caption (Id));
            if Id = Previous_Id then Lease_Row := I + 1; end if;
         end;
      end loop;
      Lease_Filter.Set_Selected (Lease_Row);

      All_Items.Load;
      for Item of All_Items loop Present (Payment_Year (Item.Date)) := True; end loop;
      -- Do not silently widen the filter after removing its last payment.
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

   overriding procedure On_Click (Item : in out Delete_All_Button_Type) is
      pragma Unreferenced (Item);
      Visible : constant IMO.Payments.Payment_List_Type := Items;
      Lease_Id : constant Id_Type := Selected_Lease_Id;
      Year : constant Natural := Selected_Year;
      Scope : constant String :=
        "Mietvertrag: " & (if Lease_Id = No_Id then "Alle" else Lease_Field.Get_Caption (Lease_Id)) &
        "; Jahr: " & (if Year = 0 then "Alle" else Image (Year));
   begin
      Action_Status.Set_Text ("");
      if Visible.Is_Empty then
         Action_Status.Set_Foreground (Muted);
         Action_Status.Set_Text ("Keine Zahlungen in der aktuellen Auswahl.");
         return;
      end if;
      if not IMO.GUI.Components.Dialog.Confirm_Delete
        ((if Visible.Count = 1 then "Die angezeigte Zahlung wirklich löschen? "
          else "Alle " & Image (Visible.Count) & " angezeigten Zahlungen wirklich löschen? ") &
         Scope & ". Die Bankumsätze bleiben erhalten.")
      then
         return;
      end if;
      IMO.Payments.Delete_Payments (Visible);
      Refresh;
      Action_Status.Set_Foreground (Green);
      Action_Status.Set_Text (Payment_Count (Visible.Count) & " gelöscht.");
   exception
      when E : others =>
         Action_Status.Set_Foreground ((180, 35, 35));
         Action_Status.Set_Text (Ada.Exceptions.Exception_Message (E));
   end On_Click;

   overriding procedure On_Click (Item : in out Assignment_Button_Type) is
      pragma Unreferenced (Item);
      Result : IMO.Payments.Assignment_Result_Type;
   begin
      Action_Status.Set_Text ("");
      IMO.Payments.Assign_Bank_Transactions (Result);
      Refresh;
      Action_Status.Set_Foreground (Green);
      Action_Status.Set_Text
        (Image (Result.Created) & " neu, " & Image (Result.Already_Linked) & " zugeordnet, " &
         Image (Result.Manual_Match) & " möglicherweise manuell, " &
         Image (Result.Unmatched) & " ohne Treffer, " & Image (Result.Ambiguous) &
         " mehrdeutig, " & Image (Result.Ineligible) & " nicht relevant.");
   exception
      when E : others =>
         Action_Status.Set_Foreground ((180, 35, 35));
         Action_Status.Set_Text (Ada.Exceptions.Exception_Message (E));
   end On_Click;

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
      Table_Card.Create (Parent);
      Table_Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Table_Card);
      Filter_Row.Create (Table_Card, Expand => False);
      Filter_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Lease_Filter_Panel.Create (Filter_Row, Expand => False);
      Lease_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Filter_Label.Create (Lease_Filter_Panel, "Mietvertrag");
      Style_Label (Filter_Label, Muted);
      Lease_Filter.Create (Lease_Filter_Panel);
      Lease_Filter.Set_Minimum_Size (240);
      Year_Filter_Panel.Create (Filter_Row, Expand => False);
      Year_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Year_Label.Create (Year_Filter_Panel, "Jahr");
      Style_Label (Year_Label, Muted);
      Year_Filter.Create (Year_Filter_Panel);
      Year_Filter.Set_Minimum_Size (100);
      Table.Create (Table_Card);
      Style_Table (Table);
      Ascending := True;
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Mietvertrag", 140);
      Table.Add_Column (Date_Header, 120, Clickable => True);
      Table.Add_Column ("Betrag (€)", 120);
      Table.Add_Column ("Verwendungszweck", 140);
      Table.Add_Column ("Info", 140);
      Table.Add_Column ("Kontoumsatz", 110);
      Assignment_Row.Create (Table_Card, Expand => False);
      Assignment_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Assignment_Button.Create (Assignment_Row, "Bankumsätze zuordnen");
      Assignment_Button.Set_Expansion (Horizontal => False, Vertical => False);
      Assignment_Button.Set_Background ((41, 90, 130));
      Assignment_Button.Set_Foreground (White);
      Assignment_Button.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Delete_All_Button.Create (Assignment_Row, "Alle löschen");
      Delete_All_Button.Set_Expansion (Horizontal => False, Vertical => False);
      Delete_All_Button.Set_Background ((180, 35, 35));
      Delete_All_Button.Set_Foreground (White);
      Count_Label.Create (Table_Card, "");
      Style_Label (Count_Label, Muted);
      Action_Status.Create (Table_Card, "");
      Style_Label (Action_Status, Muted);
      Editor.Create (Parent, "Neue Zahlung", Perform'Access);
      Editor.Add_Selector (Lease_Field, "Mietvertrag");
      Editor.Add_Field (Date_Field, "Datum (JJJJ-MM-TT)");
      Editor.Add_Field (Amount_Field, "Betrag (€)");
      Editor.Add_Field (Reference_Field, "Verwendungszweck");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Payments;
