with Ada.Exceptions;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Metertypes;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Styles;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Metertypes is
   type Field_Kind is (Name_Field, Unit_Field);
   Field_Captions : constant array (Field_Kind) of Unbounded_String :=
     (Name_Field => Text ("Bezeichnung"), Unit_Field => Text ("Maßeinheit"));

   Items : IMO.Metertypes.Metertype_List_Type;
   subtype Input_Kind is Field_Kind range Name_Field .. Unit_Field;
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
      Editor.Heading.Set_Text ("Neuer Zählertyp");
      Table.Select_Row (0);
      for Field in Input_Kind loop
         Inputs (Field).Set_Text ("");
      end loop;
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
         Item : constant IMO.Metertypes.Metertype_Record_Type := Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Zählertyp #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Name_Field).Set_Text (To_String (Item.Name));
         Inputs (Unit_Field).Set_Text (To_String (Item.Unit));
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Metertypes.Metertype_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
              Item.Name,
              Item.Unit));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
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
      if Ada.Strings.Fixed.Trim (Inputs (Name_Field).Get_Text, Both) = "" then
         Field_Error (Name_Field, "Pflichtfeld");
      end if;
      if Ada.Strings.Fixed.Trim (Inputs (Unit_Field).Get_Text, Both) = "" then
         Field_Error (Unit_Field, "Pflichtfeld");
      end if;
      if not Valid then
         return False;
      end if;

      declare
         Item : IMO.Metertypes.Metertype_Type;
      begin
         if Editor_Id = No_Id then
            Item.Create;
         else
            Item.Open (Editor_Id);
         end if;
         Item.Set_Name (Inputs (Name_Field).Get_Text);
         Item.Set_Unit (Inputs (Unit_Field).Get_Text);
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
            if GUI.Dialogs.Confirm_Delete ("Zählertyp #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Metertypes.Metertype_Type;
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
      Create_Table (Table_Card, Parent, Table, "Bezeichnung");
      Table.Add_Column ("Maßeinheit", 145);
      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neuer Zählertyp",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Field (Editor.Fields, Field_Panels (Name_Field), Field_Labels (Name_Field),
                 Inputs (Name_Field), To_String (Field_Captions (Name_Field)));
      Add_Field (Editor.Fields, Field_Panels (Unit_Field), Field_Labels (Unit_Field),
                 Inputs (Unit_Field), To_String (Field_Captions (Unit_Field)));
      Refresh;
   end Build;
end GUI.Metertypes;
