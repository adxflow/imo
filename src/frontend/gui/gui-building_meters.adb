with Ada.Exceptions;
with Ada.Calendar;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Building_Meters;
with IMO.Buildings;
with IMO.Metertypes;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Selectors;
with NAT.Styles;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Building_Meters is
   type Field_Kind is (Building_Field, Metertype_Field, Number_Field, Installed_At_Field, Removed_At_Field, Info_Field);
   Field_Captions : constant array (Field_Kind) of Unbounded_String :=
     (Building_Field => Text ("Gebäude"), Metertype_Field => Text ("Zählertyp"), Number_Field => Text ("Zählernummer"), Installed_At_Field => Text ("Einbaudatum (JJJJ-MM-TT)"), Removed_At_Field => Text ("Ausbaudatum (JJJJ-MM-TT)"), Info_Field => Text ("Info"));

   Items : IMO.Building_Meters.Building_Meter_List_Type;
   Building_List : IMO.Buildings.Building_List_Type;
   Metertype_List : IMO.Metertypes.Metertype_List_Type;
   subtype Selector_Kind is Field_Kind range Building_Field .. Metertype_Field;
   Selectors : array (Selector_Kind) of NAT.Selectors.Selector_Type;
   subtype Input_Kind is Field_Kind range Number_Field .. Info_Field;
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


   function Building_Caption (Item : IMO.Buildings.Building_Record_Type) return String is
     (To_String (Item.Name) & " (#" & Image (Item.Id) & ")");

   function Building_Name (Id : Id_Type) return String is
   begin
      for Item of Building_List loop
         if Item.Id = Id then
            return Building_Caption (Item);
         end if;
      end loop;
      return "#" & Image (Id);
   end Building_Name;

   function Metertype_Caption (Item : IMO.Metertypes.Metertype_Record_Type) return String is
     (To_String (Item.Name) & " (" & To_String (Item.Unit) & ")" & " (#" & Image (Item.Id) & ")");

   function Metertype_Name (Id : Id_Type) return String is
   begin
      for Item of Metertype_List loop
         if Item.Id = Id then
            return Metertype_Caption (Item);
         end if;
      end loop;
      return "#" & Image (Id);
   end Metertype_Name;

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
      Editor.Heading.Set_Text ("Neuer Gebäudezähler");
      Table.Select_Row (0);
      for Field in Input_Kind loop
         Inputs (Field).Set_Text ("");
      end loop;
      Selectors (Building_Field).Set_Selected (if Building_List.Count = 1 then 1 else 0);
      Selectors (Metertype_Field).Set_Selected (if Metertype_List.Count = 1 then 1 else 0);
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
         Item : constant IMO.Building_Meters.Building_Meter_Record_Type := Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Gebäudezähler #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Number_Field).Set_Text (To_String (Item.Number));
         Inputs (Installed_At_Field).Set_Text (Date_Image (Item.Installed_At));
         Inputs (Removed_At_Field).Set_Text (Date_Image (Item.Removed_At));
         Inputs (Info_Field).Set_Text (To_String (Item.Info));
         Selectors (Building_Field).Set_Selected (0);
         for I in 1 .. Building_List.Count loop
            if Building_List.Element (Positive (I)).Id = Item.Building_Id then
               Selectors (Building_Field).Set_Selected (I);
               exit;
            end if;
         end loop;
         Selectors (Metertype_Field).Set_Selected (0);
         for I in 1 .. Metertype_List.Count loop
            if Metertype_List.Element (Positive (I)).Id = Item.Metertype_Id then
               Selectors (Metertype_Field).Set_Selected (I);
               exit;
            end if;
         end loop;
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Building_Meters.Building_Meter_List_Type;
      New_Building_List : IMO.Buildings.Building_List_Type;
      New_Metertype_List : IMO.Metertypes.Metertype_List_Type;
   begin
      New_Items.Load;
      New_Building_List.Load;
      New_Metertype_List.Load;
      Items := New_Items;
      Building_List := New_Building_List;
      Metertype_List := New_Metertype_List;
      Selectors (Building_Field).Clear;
      for Item of Building_List loop
         Selectors (Building_Field).Add_Item (Building_Caption (Item));
      end loop;
      Selectors (Metertype_Field).Clear;
      for Item of Metertype_List loop
         Selectors (Metertype_Field).Add_Item (Metertype_Caption (Item));
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
              Item.Number,
              Text (Building_Name (Item.Building_Id)),
              Text (Metertype_Name (Item.Metertype_Id)),
              Text (Date_Image (Item.Installed_At)),
              Text (Date_Image (Item.Removed_At)),
              Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Building_Row : constant Natural := Selectors (Building_Field).Get_Selected;
      Metertype_Row : constant Natural := Selectors (Metertype_Field).Get_Selected;
      Installed_At : Time_Type := No_Time;
      Previous_Installed_At, Previous_Removed_At : Time_Type := No_Time;
      Removed_At : Time_Type := No_Time;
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
      if Building_Row = 0 or else Building_Row > Building_List.Count then
         Field_Error (Building_Field, "Bitte auswählen");
      end if;
      if Metertype_Row = 0 or else Metertype_Row > Metertype_List.Count then
         Field_Error (Metertype_Field, "Bitte auswählen");
      end if;
      for Item of Items loop
         if Item.Id = Editor_Id then
            Previous_Installed_At := Item.Installed_At;
            Previous_Removed_At := Item.Removed_At;
            exit;
         end if;
      end loop;
      if Ada.Strings.Fixed.Trim (Inputs (Number_Field).Get_Text, Both) = "" then
         Field_Error (Number_Field, "Pflichtfeld");
      end if;
      begin
         Installed_At := Parse_Date (Inputs (Installed_At_Field).Get_Text, Previous_Installed_At);
         if Installed_At = No_Time then
            Field_Error (Installed_At_Field, "Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Field_Error (Installed_At_Field, "Ungültiges Datum");
      end;
      begin
         Removed_At := Parse_Date (Inputs (Removed_At_Field).Get_Text, Previous_Removed_At);
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Field_Error (Removed_At_Field, "Ungültiges Datum");
      end;
      if Installed_At /= No_Time and then Removed_At /= No_Time
        and then Removed_At < Installed_At
      then
         Field_Error (Removed_At_Field, "Vor Einbaudatum");
      end if;
      if not Valid then
         return False;
      end if;

      declare
         Item : IMO.Building_Meters.Building_Meter_Type;
         Building_Id : constant Id_Type := Building_List.Element (Positive (Building_Row)).Id;
         Building : IMO.Buildings.Building_Type;
         Metertype_Id : constant Id_Type := Metertype_List.Element (Positive (Metertype_Row)).Id;
         Metertype : IMO.Metertypes.Metertype_Type;
      begin
         if Editor_Id = No_Id then
            Building.Open (Building_Id);
            Metertype.Open (Metertype_Id);
            Item.Create (Building, Metertype);
         else
            Item.Open (Editor_Id);
            if Item.Get_Building_Id /= Building_Id then
               Field_Error (Building_Field, "Änderung nicht erlaubt");
            end if;
            if Item.Get_Metertype_Id /= Metertype_Id then
               Field_Error (Metertype_Field, "Änderung nicht erlaubt");
            end if;
            if not Valid then
               return False;
            end if;
         end if;
         Item.Set_Number (Inputs (Number_Field).Get_Text);
         Item.Set_Installed_At (Installed_At);
         Item.Set_Removed_At (Removed_At);
         Item.Set_Info (Inputs (Info_Field).Get_Text);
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
            if GUI.Dialogs.Confirm_Delete ("Gebäudezähler #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Building_Meters.Building_Meter_Type;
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
      Create_Table (Table_Card, Parent, Table, "Zählernummer");
      Table.Add_Column ("Gebäude", 170);
      Table.Add_Column ("Zählertyp", 150);
      Table.Add_Column ("Einbau", 105);
      Table.Add_Column ("Ausbau", 105);
      Table.Add_Column ("Info", 160);
      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neuer Gebäudezähler",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Selector (Editor.Fields, Field_Panels (Building_Field), Field_Labels (Building_Field),
                    Selectors (Building_Field), To_String (Field_Captions (Building_Field)));
      Add_Selector (Editor.Fields, Field_Panels (Metertype_Field), Field_Labels (Metertype_Field),
                    Selectors (Metertype_Field), To_String (Field_Captions (Metertype_Field)));
      Add_Field (Editor.Fields, Field_Panels (Number_Field), Field_Labels (Number_Field),
                 Inputs (Number_Field), To_String (Field_Captions (Number_Field)));
      Add_Field (Editor.Fields, Field_Panels (Installed_At_Field), Field_Labels (Installed_At_Field),
                 Inputs (Installed_At_Field), To_String (Field_Captions (Installed_At_Field)));
      Add_Field (Editor.Fields, Field_Panels (Removed_At_Field), Field_Labels (Removed_At_Field),
                 Inputs (Removed_At_Field), To_String (Field_Captions (Removed_At_Field)));
      Add_Field (Editor.Fields, Field_Panels (Info_Field), Field_Labels (Info_Field),
                 Inputs (Info_Field), To_String (Field_Captions (Info_Field)));
      Refresh;
   end Build;
end GUI.Building_Meters;
