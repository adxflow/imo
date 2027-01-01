with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Metertypes;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Metertypes is
   Items : IMO.Metertypes.Metertype_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Name_Field : Entry_Field_Type;
   Unit_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Name_Field.Clear_Error;
      Unit_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neuer Zählertyp");
      Table.Select_Row (0);
      Name_Field.Set_Text ("");
      Unit_Field.Set_Text ("");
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
         Item : constant IMO.Metertypes.Metertype_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Zählertyp #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Name_Field.Set_Text (To_String (Item.Name));
         Unit_Field.Set_Text (To_String (Item.Unit));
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
      Item : IMO.Metertypes.Metertype_Type;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Ada.Strings.Fixed.Trim (Name_Field.Get_Text, Both) = "" then
         Name_Field.Set_Error ("Pflichtfeld");
      end if;
      if Ada.Strings.Fixed.Trim (Unit_Field.Get_Text, Both) = "" then
         Unit_Field.Set_Error ("Pflichtfeld");
      end if;
      if Name_Field.Has_Error or else Unit_Field.Has_Error then
         return False;
      end if;
      if Editor_Id = No_Id then
         Item.Create;
      else
         Item.Open (Editor_Id);
      end if;
      Item.Set_Name (Name_Field.Get_Text);
      Item.Set_Unit (Unit_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Metertypes.Metertype_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Zählertyp",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Bezeichnung");
      Table.Add_Column ("Maßeinheit", 145);
      Editor.Create (Parent, "Neuer Zählertyp", Perform'Access);
      Editor.Add_Field (Name_Field, "Bezeichnung");
      Editor.Add_Field (Unit_Field, "Maßeinheit");
      Refresh;
   end Build;
end IMO.GUI.Metertypes;
