with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Properties;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Types; use GUI.Types;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Properties is
   function Property_Name (List : IMO.Properties.Property_List_Type;
                           Id : Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Property_Name;

   type Field_Kind is (Name_Field);

   Items : IMO.Properties.Property_List_Type;
   Table_Card : NAT.Panels.Panel_Type;
   Editor : Editor_Layout_Type;
   Field_Panels : array (Field_Kind) of NAT.Panels.Panel_Type;
   Field_Labels : array (Field_Kind) of NAT.Labels.Label_Type;
   Inputs : array (Field_Kind) of NAT.Entries.Entry_Type;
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

   procedure Reset_Form is
   begin
      Editor_Id := No_Id;
      Editor.Heading.Set_Text ("Neue Liegenschaft");
      Table.Select_Row (0);
      for Field in Field_Kind loop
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
         Item : constant IMO.Properties.Property_Record_Type := Items.Element (Positive (Row));
      begin
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Liegenschaft #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Name_Field).Set_Text (To_String (Item.Name));
      end;
   end Load_Form;

   procedure Refresh is
   begin
      Items.Load;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)), Item.Name));
      end loop;
      Reset_Form;
   end Refresh;

   procedure Save_Entity is
      Item : IMO.Properties.Property_Type;
   begin
      if Editor_Id = No_Id then Item.Create; else Item.Open (Editor_Id); end if;
      Item.Set_Name (Inputs (Name_Field).Get_Text);
      Item.Save;
   end Save_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      case Action is
         when New_Item =>
            Reset_Form;
         when Save_Item =>
            Save_Entity;
            Refresh;
            Editor.Status.Set_Text ("Gespeichert.");
         when Delete_Item =>
            if Editor_Id = No_Id then
               Editor.Status.Set_Text ("Bitte einen Datensatz auswählen.");
               return;
            end if;
            if GUI.Dialogs.Confirm_Delete ("Liegenschaft #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Properties.Property_Type;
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
      when Constraint_Error =>
         Editor.Status.Set_Text ("Bitte gültige Eingabewerte verwenden.");
   end Perform;

   procedure Build (Parent : in out NAT.Panels.Panel_Type) is
   begin
      Create_Table (Table_Card, Parent, Table);

      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neue Liegenschaft",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Field (Editor.Fields, Field_Panels (Name_Field), Field_Labels (Name_Field),
                 Inputs (Name_Field), "Bezeichnung");
      Refresh;
   end Build;
end GUI.Properties;
