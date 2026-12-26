with Ada.Exceptions;
with Ada.Calendar;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Unit_Meter_Readings;
with IMO.Unit_Meters;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Selectors;
with NAT.Styles;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Unit_Meter_Readings is
   type Field_Kind is (Unit_Meter_Field, Date_Field, Value_Field);
   Field_Captions : constant array (Field_Kind) of Unbounded_String :=
     (Unit_Meter_Field => Text ("Zähler"), Date_Field => Text ("Datum (JJJJ-MM-TT)"), Value_Field => Text ("Zählerstand"));

   Items : IMO.Unit_Meter_Readings.Unit_Meter_Reading_List_Type;
   Unit_Meter_List : IMO.Unit_Meters.Unit_Meter_List_Type;
   subtype Selector_Kind is Field_Kind range Unit_Meter_Field .. Unit_Meter_Field;
   Selectors : array (Selector_Kind) of NAT.Selectors.Selector_Type;
   subtype Input_Kind is Field_Kind range Date_Field .. Value_Field;
   Table_Card : NAT.Panels.Panel_Type;
   Editor : Editor_Layout_Type;
   Field_Panels : array (Field_Kind) of NAT.Panels.Panel_Type;
   Field_Labels : array (Field_Kind) of NAT.Labels.Label_Type;
   Inputs : array (Input_Kind) of NAT.Entries.Entry_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Load_Form;
   procedure Perform (Action : Action_Kind);

   type Entity_Table is new NAT.Tables.Table_Type with null record;
   overriding procedure On_Select (Item : in out Entity_Table);
   overriding procedure On_Activate (Item : in out Entity_Table);

   overriding procedure On_Select (Item : in out Entity_Table) is
      pragma Unreferenced (Item);
   begin
      Load_Form;
   end On_Select;

   overriding procedure On_Activate (Item : in out Entity_Table) is
      pragma Unreferenced (Item);
   begin
      Load_Form;
   end On_Activate;
   Table : Entity_Table;

   type Action_Button is new NAT.Buttons.Button_Type with record
      Action : Action_Kind := New_Item;
   end record;
   overriding procedure On_Click (Item : in out Action_Button);
   overriding procedure On_Click (Item : in out Action_Button) is
   begin
      Perform (Item.Action);
   end On_Click;
   Buttons : array (Action_Kind) of Action_Button;


   function Unit_Meter_Caption (Item : IMO.Unit_Meters.Unit_Meter_Record_Type) return String is
     (To_String (Item.Number) & " (#" & Image (Item.Id) & ")");

   function Unit_Meter_Name (Id : Id_Type) return String is
   begin
      for Item of Unit_Meter_List loop
         if Item.Id = Id then
            return Unit_Meter_Caption (Item);
         end if;
      end loop;
      return "#" & Image (Id);
   end Unit_Meter_Name;

   procedure Clear_Errors is
   begin
      for Field in Field_Kind loop
         Field_Labels (Field).Set_Text (To_String (Field_Captions (Field)));
         Field_Labels (Field).Set_Foreground (Muted);
      end loop;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Heading.Set_Text ("Neuer Einheitenzählerstand");
      Table.Select_Row (0);
      for Field in Input_Kind loop
         Inputs (Field).Set_Text ("");
      end loop;
      Selectors (Unit_Meter_Field).Set_Selected (if Unit_Meter_List.Count = 1 then 1 else 0);
      Editor.Status.Set_Text ("");
   end Reset_Form;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Unit_Meter_Readings.Unit_Meter_Reading_Record_Type := Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Einheitenzählerstand #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Date_Field).Set_Text (Date_Image (Item.Date));
         Inputs (Value_Field).Set_Text (Reading_Image (Item.Value));
         Selectors (Unit_Meter_Field).Set_Selected (0);
         for I in 1 .. Unit_Meter_List.Count loop
            if Unit_Meter_List.Element (Positive (I)).Id = Item.Unit_Meter_Id then
               Selectors (Unit_Meter_Field).Set_Selected (I);
               exit;
            end if;
         end loop;
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Unit_Meter_Readings.Unit_Meter_Reading_List_Type;
      New_Unit_Meter_List : IMO.Unit_Meters.Unit_Meter_List_Type;
   begin
      New_Items.Load;
      New_Unit_Meter_List.Load;
      Items := New_Items;
      Unit_Meter_List := New_Unit_Meter_List;
      Selectors (Unit_Meter_Field).Clear;
      for Item of Unit_Meter_List loop
         Selectors (Unit_Meter_Field).Add_Item (Unit_Meter_Caption (Item));
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
              Text (Unit_Meter_Name (Item.Unit_Meter_Id)),
              Text (Date_Image (Item.Date)),
              Text (Reading_Image (Item.Value))));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Unit_Meter_Row : constant Natural := Selectors (Unit_Meter_Field).Get_Selected;
      Date, Previous_Date : Time_Type := No_Time;
      Value : Reading_Type := 0.0;
      Valid : Boolean := True;
      Error_Color : constant NAT.Styles.Color_Type := (180, 35, 35);

      procedure Field_Error (Field : Field_Kind; Message : String) is
      begin
         Field_Labels (Field).Set_Text (To_String (Field_Captions (Field)) & " – " & Message);
         Field_Labels (Field).Set_Foreground (Error_Color);
         Valid := False;
      end Field_Error;
   begin
      Clear_Errors;
      Editor.Status.Set_Text ("");
      if Unit_Meter_Row = 0 or else Unit_Meter_Row > Unit_Meter_List.Count then
         Field_Error (Unit_Meter_Field, "Bitte auswählen");
      end if;
      for Item of Items loop
         if Item.Id = Editor_Id then
            Previous_Date := Item.Date;
            exit;
         end if;
      end loop;
      begin
         Date := Parse_Date (Inputs (Date_Field).Get_Text, Previous_Date);
         if Date = No_Time then
            Field_Error (Date_Field, "Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Field_Error (Date_Field, "Ungültiges Datum");
      end;
      begin
         Value := Parse_Reading (Inputs (Value_Field).Get_Text);
         if Value < 0.0 then
            Field_Error (Value_Field, "Darf nicht negativ sein");
         end if;
      exception
         when Constraint_Error =>
            Field_Error (Value_Field, "Ungültige Zahl");
      end;
      if Unit_Meter_Row > 0 and then Unit_Meter_Row <= Unit_Meter_List.Count
        and then Date /= No_Time
      then
         declare
            Meter : constant IMO.Unit_Meters.Unit_Meter_Record_Type :=
              Unit_Meter_List.Element (Positive (Unit_Meter_Row));
         begin
            if Date < Meter.Installed_At or else
              (Meter.Removed_At /= No_Time and then Date > Meter.Removed_At)
            then
               Field_Error (Date_Field, "Außerhalb des Einbauzeitraums");
            else
               for Reading of Items loop
                  if Reading.Id /= Editor_Id and then Reading.Unit_Meter_Id = Meter.Id
                    and then Reading.Date = Date
                  then
                     Field_Error (Date_Field, "Bereits erfasst");
                     exit;
                  end if;
               end loop;
            end if;
         end;
      end if;
      if not Valid then
         return False;
      end if;

      declare
         Item : IMO.Unit_Meter_Readings.Unit_Meter_Reading_Type;
         Unit_Meter_Id : constant Id_Type := Unit_Meter_List.Element (Positive (Unit_Meter_Row)).Id;
         Unit_Meter : IMO.Unit_Meters.Unit_Meter_Type;
      begin
         if Editor_Id = No_Id then
            Unit_Meter.Open (Unit_Meter_Id);
            Item.Create (Unit_Meter);
         else
            Item.Open (Editor_Id);
            if Item.Get_Unit_Meter_Id /= Unit_Meter_Id then
               Field_Error (Unit_Meter_Field, "Änderung nicht erlaubt");
            end if;
            if not Valid then
               return False;
            end if;
         end if;
         Item.Set_Date (Date);
         Item.Set_Value (Value);
         Item.Save;
      end;
      return True;
   end Save_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      case Action is
         when New_Item =>
            Reset_Form;
         when Save_Item =>
            if Save_Entity then
               Refresh;
               Editor.Status.Set_Text ("Gespeichert.");
            end if;
         when Delete_Item =>
            if Editor_Id = No_Id then
               Editor.Status.Set_Text ("Bitte einen Datensatz auswählen.");
               return;
            end if;
            if GUI.Dialogs.Confirm_Delete ("Einheitenzählerstand #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Unit_Meter_Readings.Unit_Meter_Reading_Type;
               begin
                  Item.Open (Editor_Id);
                  Item.Delete;
               end;
               Refresh;
               Editor.Status.Set_Text ("Gelöscht.");
            end if;
      end case;
   exception
      when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
         Editor.Status.Set_Text (Ada.Exceptions.Exception_Message (E));
   end Perform;

   procedure Build (Parent : in out NAT.Panels.Panel_Type) is
   begin
      Create_Table (Table_Card, Parent, Table, "Zähler");
      Table.Add_Column ("Datum", 150);
      Table.Add_Column ("Zählerstand", 160);
      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neuer Einheitenzählerstand",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Selector (Editor.Fields, Field_Panels (Unit_Meter_Field), Field_Labels (Unit_Meter_Field),
                    Selectors (Unit_Meter_Field), To_String (Field_Captions (Unit_Meter_Field)));
      Add_Field (Editor.Fields, Field_Panels (Date_Field), Field_Labels (Date_Field),
                 Inputs (Date_Field), To_String (Field_Captions (Date_Field)));
      Add_Field (Editor.Fields, Field_Panels (Value_Field), Field_Labels (Value_Field),
                 Inputs (Value_Field), To_String (Field_Captions (Value_Field)));
      Refresh;
   end Build;
end GUI.Unit_Meter_Readings;
