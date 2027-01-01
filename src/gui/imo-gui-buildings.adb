with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Buildings;
with IMO.Properties;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Buildings is
   Items : IMO.Buildings.Building_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Property_Field : Selector_Field_Type;
   Name_Field : Entry_Field_Type;
   Street_Field : Entry_Field_Type;
   Postal_Field : Entry_Field_Type;
   City_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Property_Field.Clear_Error;
      Name_Field.Clear_Error;
      Street_Field.Clear_Error;
      Postal_Field.Clear_Error;
      City_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neues Gebäude");
      Table.Select_Row (0);
      Name_Field.Set_Text ("");
      Street_Field.Set_Text ("");
      Postal_Field.Set_Text ("");
      City_Field.Set_Text ("");
      Property_Field.Select_Only_Item;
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
         Item : constant IMO.Buildings.Building_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Gebäude #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Name_Field.Set_Text (To_String (Item.Name));
         Street_Field.Set_Text (To_String (Item.Street));
         Postal_Field.Set_Text (To_String (Item.Postal_Code));
         City_Field.Set_Text (To_String (Item.City));
         Property_Field.Set_Id (Item.Property_Id);
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Buildings.Building_List_Type;
      Property_List : IMO.Properties.Property_List_Type;
   begin
      New_Items.Load;
      Property_List.Load;
      Items := New_Items;
      Property_Field.Clear;
      for Item of Property_List loop
         Property_Field.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Name,
                         Text (Property_Field.Get_Caption (Item.Property_Id)),
                         Item.Street,
                         Item.Postal_Code,
                         Item.City));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Buildings.Building_Type;
      Parent : IMO.Properties.Property_Type;
      Parent_Id : constant Id_Type := Property_Field.Get_Id;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Parent_Id = No_Id then
         Property_Field.Set_Error ("Bitte auswählen");
      end if;
      if Ada.Strings.Fixed.Trim (Name_Field.Get_Text, Both) = "" then
         Name_Field.Set_Error ("Pflichtfeld");
      end if;
      if Property_Field.Has_Error or else Name_Field.Has_Error then
         return False;
      end if;
      if Editor_Id = No_Id then
         Parent.Open (Parent_Id);
         Item.Create (Parent);
      else
         Item.Open (Editor_Id);
         if Item.Get_Property_Id /= Parent_Id then
            Name_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      Item.Set_Name (Name_Field.Get_Text);
      Item.Set_Street (Street_Field.Get_Text);
      Item.Set_Postal_Code (Postal_Field.Get_Text);
      Item.Set_City (City_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Buildings.Building_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Gebäude",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Bezeichnung");
      Table.Add_Column ("Liegenschaft", 155);
      Table.Add_Column ("Straße", 180);
      Table.Add_Column ("Postleitzahl", 100);
      Table.Add_Column ("Ort", 145);
      Editor.Create (Parent, "Neues Gebäude", Perform'Access);
      Editor.Add_Selector (Property_Field, "Liegenschaft");
      Editor.Add_Field (Name_Field, "Bezeichnung");
      Editor.Add_Field (Street_Field, "Straße");
      Editor.Add_Field (Postal_Field, "Postleitzahl");
      Editor.Add_Field (City_Field, "Ort");
      Refresh;
   end Build;
end IMO.GUI.Buildings;
