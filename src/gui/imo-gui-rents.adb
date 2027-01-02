with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with IMO.Rents;
with IMO.Leases;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Lease_Selector;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with NAT.GUI.Styles;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Rents is
   Items : IMO.Rents.Rent_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Filter_Row, Lease_Filter_Panel, Year_Filter_Panel : NAT.GUI.Panels.Panel_Type;
   Filter_Label, Year_Label, Total_Label : NAT.GUI.Labels.Label_Type;
   Filter_Leases : IMO.Leases.Lease_List_Type;
   package Year_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Ada.Calendar.Year_Number);
   Filter_Years : Year_Vectors.Vector;
   Editor : Editor_Type;
   Lease_Field : Selector_Field_Type;
   Month_Field : Entry_Field_Type;
   Base_Rent_Field : Entry_Field_Type;
   Service_Charges_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;

   -- Row 1 means "Alle"; the following rows map to saved lease records.
   function Selected_Lease_Id return Id_Type is
      Row : constant Natural := Lease_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Leases.Count then
         return No_Id;
      end if;
      return Filter_Leases.Element (Positive (Row - 1)).Id;
   end Selected_Lease_Id;

   function Rent_Year (Month : Time_Type) return Ada.Calendar.Year_Number is
     (Ada.Calendar.Formatting.Year (Ada.Calendar.Time (Month), Time_Zone => 0));

   -- As with the lease filter, row 1 represents all values.
   function Selected_Year return Natural is
      Row : constant Natural := Year_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Filter_Years.Last_Index then
         return 0;
      end if;
      return Filter_Years.Element (Positive (Row - 1));
   end Selected_Year;

   procedure Refresh_Years is
      Previous_Year : constant Natural := Selected_Year;
      All_Rents : IMO.Rents.Rent_List_Type;
      Present : array (Ada.Calendar.Year_Number) of Boolean := (others => False);
      Selected_Row : Positive := 1;
   begin
      -- The available years are independent of the selected lease.
      All_Rents.Load;
      for Item of All_Rents loop
         Present (Rent_Year (Item.Month)) := True;
      end loop;
      Year_Filter.Clear;
      Filter_Years.Clear;
      Year_Filter.Add_Item ("Alle");
      for Year in Ada.Calendar.Year_Number loop
         if Present (Year) then
            Filter_Years.Append (Year);
            Year_Filter.Add_Item (Image (Year));
            if Year = Previous_Year then
               Selected_Row := Filter_Years.Last_Index + 1;
            end if;
         end if;
      end loop;
      Year_Filter.Set_Selected (Selected_Row);
   end Refresh_Years;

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
      if Selected_Lease_Id = No_Id then
         Lease_Field.Select_Only_Item;
      else
         Lease_Field.Set_Id (Selected_Lease_Id);
      end if;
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

   procedure Refresh_Table is
      Row : constant Natural := Lease_Filter.Get_Selected;
      Year : constant Natural := Selected_Year;
      New_Items : IMO.Rents.Rent_List_Type;
      Total : Amount_Type := 0.0;
   begin
      if Row <= 1 or else Row - 1 > Filter_Leases.Count then
         New_Items.Load;
      else
         New_Items.Load (Filter_Leases.Element (Positive (Row - 1)));
      end if;
      -- Items and table rows must always describe the same filtered snapshot.
      Items.Clear;
      Table.Clear;
      for Item of New_Items loop
         if Year = 0 or else Rent_Year (Item.Month) = Year then
            Items.Append (Item);
            Total := Total + IMO.Rents.Get_Total (Item);
            Table.Add_Row ((Text (Image (Item.Id)),
                            Text (Lease_Field.Get_Caption (Item.Lease_Id)),
                            Text (Date_Image (Item.Month)),
                            Text (Money_Image (Item.Base_Rent)),
                            Text (Money_Image (Item.Service_Charges)),
                            Item.Info,
                            Text (Money_Image (IMO.Rents.Get_Total (Item)))));
         end if;
      end loop;
      Total_Label.Set_Text ("Gesamt: " & Money_Image (Total) & " €");
      Reset_Form;
   end Refresh_Table;

   overriding procedure On_Change (Item : in out Filter_Type) is
      pragma Unreferenced (Item);
   begin
      Refresh_Table;
   end On_Change;

   procedure Refresh is
      Previous_Id : constant Id_Type := Selected_Lease_Id;
      Selected_Row : Positive := 1;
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
            if Id = Previous_Id then
               Selected_Row := I + 1;
            end if;
         end;
      end loop;
      Lease_Filter.Set_Selected (Selected_Row);
      Refresh_Years;
      Refresh_Table;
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

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Table_Card.Create (Parent);
      Table_Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Table_Card);
      Filter_Row.Create (Table_Card, Expand => False);
      Filter_Row.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Lease_Filter_Panel.Create (Filter_Row, Expand => False);
      Lease_Filter_Panel.Set_Expansion (Horizontal => False, Vertical => False);
      Lease_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Filter_Label.Create (Lease_Filter_Panel, "Mietvertrag");
      Style_Label (Filter_Label, Muted);
      Filter_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Lease_Filter.Create (Lease_Filter_Panel);
      Lease_Filter.Set_Expansion (Horizontal => True, Vertical => False);
      Lease_Filter.Set_Minimum_Size (240);

      Year_Filter_Panel.Create (Filter_Row, Expand => False);
      Year_Filter_Panel.Set_Expansion (Horizontal => False, Vertical => False);
      Year_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Year_Label.Create (Year_Filter_Panel, "Jahr");
      Style_Label (Year_Label, Muted);
      Year_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Year_Filter.Create (Year_Filter_Panel);
      Year_Filter.Set_Expansion (Horizontal => True, Vertical => False);
      Year_Filter.Set_Minimum_Size (100);
      Total_Label.Create (Filter_Row, "Gesamt: 0,00 €");
      Total_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Total_Label.Set_Text_Alignment (NAT.GUI.Styles.Right);
      Total_Label.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Total_Label.Set_Foreground (Navy);
      Table.Create (Table_Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Mietvertrag", 140);
      Table.Add_Column ("Monat", 120);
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
