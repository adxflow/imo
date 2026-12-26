with Ada.Exceptions;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Units;
with IMO.Buildings;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Selectors;
with NAT.Tables;
with GUI.Style; use GUI.Style;
with GUI.Utils; use GUI.Utils;
with GUI.Dialogs;

package body GUI.Units is
   function Area_Image (Value : IMO.Units.Area_Type) return String is
      Result : String := Ada.Strings.Fixed.Trim (IMO.Units.Area_Type'Image (Value), Both);
   begin
      for C of Result loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return Result;
   end Area_Image;

   function Parse_Area (Value : String) return IMO.Units.Area_Type is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      for C of S loop
         if C = ',' then C := '.'; end if;
      end loop;
      return IMO.Units.Area_Type'Value (S);
   end Parse_Area;

   type Field_Kind is (Name_Field, Area_Field, Floor_Field, Info_Field);

   Items : IMO.Units.Unit_List_Type;
   Parents : IMO.Buildings.Building_List_Type;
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
      Editor.Heading.Set_Text ("Neue Einheit");
      Table.Select_Row (0);
      for Field in Field_Kind loop
         Inputs (Field).Set_Text (if Field = Floor_Field then "0" else "");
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
         Item : constant IMO.Units.Unit_Record_Type := Items.Element (Positive (Row));
      begin
         Editor_Id := Item.Id;
         Editor.Heading.Set_Text ("Einheit #" & Image (Editor_Id));
         Editor.Status.Set_Text ("");
         Inputs (Name_Field).Set_Text (To_String (Item.Name));
         Inputs (Area_Field).Set_Text (Area_Image (Item.Area));
         Inputs (Floor_Field).Set_Text (Image (Item.Floor));
         Inputs (Info_Field).Set_Text (To_String (Item.Info));
         Parent_Selector.Set_Selected (0);
         for I in 1 .. Parents.Count loop
            if Parents.Element (Positive (I)).Id = Item.Building_Id then
               Parent_Selector.Set_Selected (I);
               exit;
            end if;
         end loop;
      end;
   end Load_Form;

   procedure Refresh is
      function Building_Name (Id : Id_Type) return String is
      begin
         for Item of Parents loop
            if Item.Id = Id then
               return To_String (Item.Name) & " (#" & Image (Id) & ")";
            end if;
         end loop;
         return "#" & Image (Id);
      end Building_Name;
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
              Text (Building_Name (Item.Building_Id)),
              Text (Area_Image (Item.Area)), Text (Image (Item.Floor)), Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   procedure Save_Entity is
      Parent_Row : constant Natural := Parent_Selector.Get_Selected;
   begin
      if Parent_Row = 0 or else Parent_Row > Parents.Count then
         raise IMO.Data_Error with "Bitte ein Gebäude auswählen.";
      end if;
      declare
         Item : IMO.Units.Unit_Type;
         Id : constant Id_Type := Parents.Element (Positive (Parent_Row)).Id;
         Parent : IMO.Buildings.Building_Type;
         Area : constant IMO.Units.Area_Type := Parse_Area (Inputs (Area_Field).Get_Text);
         Floor : constant Integer := Integer'Value (Inputs (Floor_Field).Get_Text);
      begin
         if Editor_Id = No_Id then
            Parent.Open (Id);
            Item.Create (Parent);
         else
            Item.Open (Editor_Id);
            if Item.Get_Building_Id /= Id then
               raise IMO.Data_Error with "Das Gebäude einer bestehenden Einheit kann nicht geändert werden.";
            end if;
         end if;
         Item.Set_Name (Inputs (Name_Field).Get_Text);
         Item.Set_Area (Area);
         Item.Set_Floor (Floor);
         Item.Set_Info (Inputs (Info_Field).Get_Text);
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
            if GUI.Dialogs.Confirm_Delete ("Einheit #" & Image (Editor_Id) & " wirklich löschen?")
            then
               declare
                  Item : IMO.Units.Unit_Type;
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
      Table.Add_Column ("Gebäude", 230);
      Table.Add_Column ("Fläche (m²)", 130);
      Table.Add_Column ("Geschoss", 100);
      Table.Add_Column ("Info", 200);
      for Action in Action_Kind loop
         Buttons (Action).Action := Action;
      end loop;
      Create_Editor (Editor, Parent, "Neue Einheit",
                     Buttons (New_Item), Buttons (Save_Item), Buttons (Delete_Item));
      Add_Selector (Editor.Fields, Parent_Field, Parent_Label, Parent_Selector, "Gebäude");
      Add_Field (Editor.Fields, Field_Panels (Name_Field), Field_Labels (Name_Field),
                 Inputs (Name_Field), "Bezeichnung");
      Add_Field (Editor.Fields, Field_Panels (Area_Field), Field_Labels (Area_Field),
                 Inputs (Area_Field), "Fläche (m²)");
      Add_Field (Editor.Fields, Field_Panels (Floor_Field), Field_Labels (Floor_Field),
                 Inputs (Floor_Field), "Geschoss");
      Add_Field (Editor.Fields, Field_Panels (Info_Field), Field_Labels (Info_Field),
                 Inputs (Info_Field), "Info");
      Refresh;
   end Build;
end GUI.Units;
