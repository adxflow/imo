with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Buildings;
with IMO.Properties;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Selectors;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Buildings is
   function Building_Name (List : IMO.Buildings.Building_List_Type;
                           Id : Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Building_Name;

   type Field_Kind is (Name_Field, Street_Field, Postal_Field, City_Field);

   Items : IMO.Buildings.Building_List_Type;
   Parents : IMO.Properties.Property_List_Type;
   Table_Card : NAT.Panels.Panel_Type;
   Editor : Editor_Layout_Type;
   Field_Panels : array (Field_Kind) of NAT.Panels.Panel_Type;
   Field_Labels : array (Field_Kind) of NAT.Labels.Label_Type;
   Inputs : array (Field_Kind) of NAT.Entries.Entry_Type;
   Parent_Field : NAT.Panels.Panel_Type;
   Parent_Label : NAT.Labels.Label_Type;
   Parent_Selector : NAT.Selectors.Selector_Type;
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
      Editor.Heading.Set_Text ("Neues Gebäude");
      Table.Select_Row (0);
      for Field in Field_Kind loop
         Inputs (Field).Set_Text ("");
      end loop;
      Parent_Selector.Set_Selected (if Parents.Count = 1 then 1 else 0);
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
         Item : constant IMO.Buildings.Building_Record_Type := Items.Element (Positive (Row));
      begin
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Gebäude #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Name_Field).Set_Text (To_String (Item.Name));
         Inputs (Street_Field).Set_Text (To_String (Item.Street));
         Inputs (Postal_Field).Set_Text (To_String (Item.Postal_Code));
         Inputs (City_Field).Set_Text (To_String (Item.City));
         Parent_Selector.Set_Selected (0);
         for I in 1 .. Parents.Count loop
            if Parents.Element (Positive (I)).Id = Item.Property_Id then
               Parent_Selector.Set_Selected (I);
               exit;
            end if;
         end loop;
      end;
   end Load_Form;

   procedure Refresh is
      function Property_Name (Id : Id_Type) return String is
      begin
         for Item of Parents loop
            if Item.Id = Id then
               return To_String (Item.Name) & " (#" & Image (Id) & ")";
            end if;
         end loop;
         return "#" & Image (Id);
      end Property_Name;
   begin
      Items.Load;
      Parents.Load;
      Parent_Selector.Clear;
      for Item of Parents loop
         Parent_Selector.Add_Item (To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)), Item.Name,
              Text (Property_Name (Item.Property_Id)), Item.Street,
              Item.Postal_Code, Item.City));
      end loop;
      Reset_Form;
   end Refresh;

   procedure Save_Entity is
      Parent_Row : constant Natural := Parent_Selector.Get_Selected;
   begin
      if Parent_Row = 0 or else Parent_Row > Parents.Count then
         raise IMO.Data_Error with "Bitte eine Liegenschaft auswählen.";
      end if;
      declare
         Item : IMO.Buildings.Building_Type;
         Id : constant Id_Type := Parents.Element (Positive (Parent_Row)).Id;
         Parent : IMO.Properties.Property_Type;
      begin
         if Editor_Id = No_Id then
            Parent.Open (Id);
            Item.Create (Parent);
         else
            Item.Open (Editor_Id);
            if Item.Get_Property_Id /= Id then
               raise IMO.Data_Error with "Die Liegenschaft eines bestehenden Gebäudes kann nicht geändert werden.";
            end if;
         end if;
         Item.Set_Name (Inputs (Name_Field).Get_Text);
         Item.Set_Street (Inputs (Street_Field).Get_Text);
         Item.Set_Postal_Code (Inputs (Postal_Field).Get_Text);
         Item.Set_City (Inputs (City_Field).Get_Text);
         Item.Save;
      end;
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
            if GUI.Dialogs.Confirm_Delete ("Gebäude #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Buildings.Building_Type;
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
      Table.Add_Column ("Liegenschaft", 155);
      Table.Add_Column ("Straße", 180);
      Table.Add_Column ("Postleitzahl", 100);
      Table.Add_Column ("Ort", 145);
      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neues Gebäude",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Selector (Editor.Fields, Parent_Field, Parent_Label, Parent_Selector, "Liegenschaft");
      Add_Field (Editor.Fields, Field_Panels (Name_Field), Field_Labels (Name_Field),
                 Inputs (Name_Field), "Bezeichnung");
      Add_Field (Editor.Fields, Field_Panels (Street_Field), Field_Labels (Street_Field),
                 Inputs (Street_Field), "Straße");
      Add_Field (Editor.Fields, Field_Panels (Postal_Field), Field_Labels (Postal_Field),
                 Inputs (Postal_Field), "Postleitzahl");
      Add_Field (Editor.Fields, Field_Panels (City_Field), Field_Labels (City_Field),
                 Inputs (City_Field), "Ort");
      Refresh;
   end Build;
end GUI.Buildings;
