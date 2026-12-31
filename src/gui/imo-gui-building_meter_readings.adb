with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Building_Meter_Readings;
with IMO.Building_Meters;
with Ada.Calendar;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Building_Meter_Readings is
   Items : IMO.Building_Meter_Readings.Building_Meter_Reading_List_Type;
   Table_Card : NAT.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Meter_Field : Selector_Field_Type;
   Date_Field : Entry_Field_Type;
   Value_Field : Entry_Field_Type;
   Meters : IMO.Building_Meters.Building_Meter_List_Type;
   Editor_Id : Id_Type := No_Id;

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
      Meter_Field.Select_Only_Item;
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

   procedure Refresh is
      New_Items : IMO.Building_Meter_Readings.Building_Meter_Reading_List_Type;
      Meter_List : IMO.Building_Meters.Building_Meter_List_Type;
   begin
      New_Items.Load;
      Meter_List.Load;
      Items := New_Items;
      Meters := Meter_List;
      Meter_Field.Clear;
      for Item of Meter_List loop
         Meter_Field.Add_Item (Item.Id, To_String (Item.Number) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Meter_Field.Get_Caption (Item.Building_Meter_Id)),
                         Text (Date_Image (Item.Date)),
                         Text (Reading_Image (Item.Value))));
      end loop;
      Reset_Form;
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
                  for Reading of Items loop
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

   procedure Build (Parent : in out NAT.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Zähler");
      Table.Add_Column ("Datum", 150);
      Table.Add_Column ("Zählerstand", 160);
      Editor.Create (Parent, "Neuer Gebäudezählerstand", Perform'Access);
      Editor.Add_Selector (Meter_Field, "Zähler");
      Editor.Add_Field (Date_Field, "Datum (JJJJ-MM-TT)");
      Editor.Add_Field (Value_Field, "Zählerstand");
      Refresh;
   end Build;
end IMO.GUI.Building_Meter_Readings;
