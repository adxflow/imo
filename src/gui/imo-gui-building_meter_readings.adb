with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Building_Meter_Readings;
with IMO.Building_Meters;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Containers.Vectors;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Building_Meter_Readings is
   -- Keep all readings for validation, and a separate snapshot for visible rows.
   All_Items, Items : IMO.Building_Meter_Readings.Building_Meter_Reading_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Filter_Row, Meter_Filter_Panel, Year_Filter_Panel : NAT.GUI.Panels.Panel_Type;
   Filter_Label, Year_Label : NAT.GUI.Labels.Label_Type;
   Editor : Editor_Type;
   Meters : IMO.Building_Meters.Building_Meter_List_Type;

   package Year_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Ada.Calendar.Year_Number);
   Filter_Years : Year_Vectors.Vector;

   -- Row 1 means "Alle"; the following rows map to saved meters.
   function Selected_Meter_Id return Id_Type is
      Row : constant Natural := Meter_Filter.Get_Selected;
   begin
      if Row <= 1 or else Row - 1 > Meters.Count then
         return No_Id;
      end if;
      return Meters.Element (Positive (Row - 1)).Id;
   end Selected_Meter_Id;

   function Reading_Year (Date : Time_Type) return Ada.Calendar.Year_Number is
     (Ada.Calendar.Formatting.Year (Ada.Calendar.Time (Date), Time_Zone => 0));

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
      Present : array (Ada.Calendar.Year_Number) of Boolean := (others => False);
      Selected_Row : Positive := 1;
   begin
      -- Available years are independent of the selected meter.
      for Item of All_Items loop
         Present (Reading_Year (Item.Date)) := True;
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
      Meter_Field.Clear_Error;
      Date_Field.Clear_Error;
      Value_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neuer Gebäudezählerstand");
      Table.Select_Row (0);
      Date_Field.Set_Text ("");
      Value_Field.Set_Text ("");
      if Selected_Meter_Id = No_Id then
         Meter_Field.Select_Only_Item;
      else
         Meter_Field.Set_Id (Selected_Meter_Id);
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
         Item : constant IMO.Building_Meter_Readings.Building_Meter_Reading_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Gebäudezählerstand #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Date_Field.Set_Text (Date_Image (Item.Date));
         Value_Field.Set_Text (Reading_Image (Item.Value));
         Meter_Field.Set_Id (Item.Building_Meter_Id);
      end;
   end Load_Form;

   procedure Refresh_Table is
      Meter_Id : constant Id_Type := Selected_Meter_Id;
      Year : constant Natural := Selected_Year;
   begin
      Items.Clear;
      Table.Clear;
      for Item of All_Items loop
         if (Meter_Id = No_Id or else Item.Building_Meter_Id = Meter_Id)
           and then (Year = 0 or else Reading_Year (Item.Date) = Year)
         then
            Items.Append (Item);
            Table.Add_Row ((Text (Image (Item.Id)),
                            Text (Meter_Field.Get_Caption (Item.Building_Meter_Id)),
                            Text (Date_Image (Item.Date)),
                            Text (Reading_Image (Item.Value))));
         end if;
      end loop;
      Reset_Form;
   end Refresh_Table;

   overriding procedure On_Change (Item : in out Filter_Type) is
      pragma Unreferenced (Item);
   begin
      Refresh_Table;
   end On_Change;

   procedure Refresh is
      Previous_Id : constant Id_Type := Selected_Meter_Id;
      Selected_Row : Positive := 1;
   begin
      All_Items.Load;
      Meters.Load;
      Meter_Field.Clear;
      Meter_Filter.Clear;
      Meter_Filter.Add_Item ("Alle");
      for I in Meters.First_Index .. Meters.Last_Index loop
         declare
            Item : constant IMO.Building_Meters.Building_Meter_Record_Type := Meters.Element (I);
            Caption : constant String := To_String (Item.Number) & " (#" & Image (Item.Id) & ")";
         begin
            Meter_Field.Add_Item (Item.Id, Caption);
            Meter_Filter.Add_Item (Caption);
            if Item.Id = Previous_Id then
               Selected_Row := I + 1;
            end if;
         end;
      end loop;
      Meter_Filter.Set_Selected (Selected_Row);
      Refresh_Years;
      Refresh_Table;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Building_Meter_Readings.Building_Meter_Reading_Type;
      Parent : IMO.Building_Meters.Building_Meter_Type;
      Meter_Id : constant Id_Type := Meter_Field.Get_Id;
      Date, Previous_Date : Time_Type := No_Time;
      Value : Reading_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Meter_Id = No_Id then
         Meter_Field.Set_Error ("Bitte auswählen");
      end if;
      for Record_Item of Items loop
         if Record_Item.Id = Editor_Id then
            Previous_Date := Record_Item.Date;
            exit;
         end if;
      end loop;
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
         Value := Parse_Reading (Value_Field.Get_Text);
         if Value < 0.0 then
            Value_Field.Set_Error ("Darf nicht negativ sein");
         end if;
      exception
         when Constraint_Error =>
            Value_Field.Set_Error ("Ungültige Zahl");
      end;

      if Meter_Id /= No_Id and then Date /= No_Time then
         for Meter of Meters loop
            if Meter.Id = Meter_Id then
               if Date < Meter.Installed_At or else
                 (Meter.Removed_At /= No_Time and then Date > Meter.Removed_At)
               then
                  Date_Field.Set_Error ("Außerhalb des Einbauzeitraums");
               else
                  for Reading of All_Items loop
                     if Reading.Id /= Editor_Id and then Reading.Building_Meter_Id = Meter.Id
                       and then Reading.Date = Date
                     then
                        Date_Field.Set_Error ("Bereits erfasst");
                        exit;
                     end if;
                  end loop;
               end if;
               exit;
            end if;
         end loop;
      end if;
      if Meter_Field.Has_Error or else Date_Field.Has_Error or else Value_Field.Has_Error then
         return False;
      end if;

      if Editor_Id = No_Id then
         Parent.Open (Meter_Id);
         Item.Create (Parent);
      else
         Item.Open (Editor_Id);
         if Item.Get_Building_Meter_Id /= Meter_Id then
            Meter_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      Item.Set_Date (Date);
      Item.Set_Value (Value);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Building_Meter_Readings.Building_Meter_Reading_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Gebäudezählerstand",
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

      Meter_Filter_Panel.Create (Filter_Row, Expand => False);
      Meter_Filter_Panel.Set_Expansion (Horizontal => False, Vertical => False);
      Meter_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Filter_Label.Create (Meter_Filter_Panel, "Zähler");
      Style_Label (Filter_Label, Muted);
      Filter_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Meter_Filter.Create (Meter_Filter_Panel);
      Meter_Filter.Set_Expansion (Horizontal => True, Vertical => False);
      Meter_Filter.Set_Minimum_Size (240);

      Year_Filter_Panel.Create (Filter_Row, Expand => False);
      Year_Filter_Panel.Set_Expansion (Horizontal => False, Vertical => False);
      Year_Filter_Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Year_Label.Create (Year_Filter_Panel, "Jahr");
      Style_Label (Year_Label, Muted);
      Year_Label.Set_Expansion (Horizontal => True, Vertical => False);
      Year_Filter.Create (Year_Filter_Panel);
      Year_Filter.Set_Expansion (Horizontal => True, Vertical => False);
      Year_Filter.Set_Minimum_Size (100);

      Table.Create (Table_Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Zähler", 140);
      Table.Add_Column ("Datum", 150);
      Table.Add_Column ("Zählerstand", 160);
      Editor.Create (Parent, "Neuer Gebäudezählerstand", Perform'Access);
      Editor.Add_Selector (Meter_Field, "Zähler");
      Editor.Add_Field (Date_Field, "Datum (JJJJ-MM-TT)");
      Editor.Add_Field (Value_Field, "Zählerstand");
      Refresh;
   end Build;
end IMO.GUI.Building_Meter_Readings;
