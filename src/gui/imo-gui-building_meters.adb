with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Building_Meters;
with IMO.Buildings;
with IMO.Metertypes;
with Ada.Calendar;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Building_Meters is
   Items : IMO.Building_Meters.Building_Meter_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Building_Field : Selector_Field_Type;
   Metertype_Field : Selector_Field_Type;
   Number_Field : Entry_Field_Type;
   Installed_At_Field : Entry_Field_Type;
   Removed_At_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Building_Field.Clear_Error;
      Metertype_Field.Clear_Error;
      Number_Field.Clear_Error;
      Installed_At_Field.Clear_Error;
      Removed_At_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neuer Gebäudezähler");
      Table.Select_Row (0);
      Number_Field.Set_Text ("");
      Installed_At_Field.Set_Text ("");
      Removed_At_Field.Set_Text ("");
      Info_Field.Set_Text ("");
      Building_Field.Select_Only_Item;
      Metertype_Field.Select_Only_Item;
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
         Item : constant IMO.Building_Meters.Building_Meter_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Gebäudezähler #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Number_Field.Set_Text (To_String (Item.Number));
         Installed_At_Field.Set_Text (Date_Image (Item.Installed_At));
         Removed_At_Field.Set_Text (Date_Image (Item.Removed_At));
         Info_Field.Set_Text (To_String (Item.Info));
         Building_Field.Set_Id (Item.Building_Id);
         Metertype_Field.Set_Id (Item.Metertype_Id);
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Building_Meters.Building_Meter_List_Type;
      Building_List : IMO.Buildings.Building_List_Type;
      Metertype_List : IMO.Metertypes.Metertype_List_Type;
   begin
      New_Items.Load;
      Building_List.Load;
      Metertype_List.Load;
      Items := New_Items;
      Building_Field.Clear;
      for Item of Building_List loop
         Building_Field.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Metertype_Field.Clear;
      for Item of Metertype_List loop
         Metertype_Field.Add_Item (Item.Id, To_String (Item.Name) & " (" & To_String (Item.Unit) & ") (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Number,
                         Text (Building_Field.Get_Caption (Item.Building_Id)),
                         Text (Metertype_Field.Get_Caption (Item.Metertype_Id)),
                         Text (Date_Image (Item.Installed_At)),
                         Text (Date_Image (Item.Removed_At)),
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Building_Meters.Building_Meter_Type;
      Parent : IMO.Buildings.Building_Type;
      Metertype : IMO.Metertypes.Metertype_Type;
      Parent_Id : constant Id_Type := Building_Field.Get_Id;
      Metertype_Id : constant Id_Type := Metertype_Field.Get_Id;
      Installed_At, Removed_At : Time_Type := No_Time;
      Previous_Installed_At, Previous_Removed_At : Time_Type := No_Time;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Parent_Id = No_Id then
         Building_Field.Set_Error ("Bitte auswählen");
      end if;
      if Metertype_Id = No_Id then
         Metertype_Field.Set_Error ("Bitte auswählen");
      end if;
      for Record_Item of Items loop
         if Record_Item.Id = Editor_Id then
            Previous_Installed_At := Record_Item.Installed_At;
            Previous_Removed_At := Record_Item.Removed_At;
            exit;
         end if;
      end loop;
      if Ada.Strings.Fixed.Trim (Number_Field.Get_Text, Both) = "" then
         Number_Field.Set_Error ("Pflichtfeld");
      end if;
      begin
         Installed_At := Parse_Date (Installed_At_Field.Get_Text, Previous_Installed_At);
         if Installed_At = No_Time then
            Installed_At_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Installed_At_Field.Set_Error ("Ungültiges Datum");
      end;
      begin
         Removed_At := Parse_Date (Removed_At_Field.Get_Text, Previous_Removed_At);
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Removed_At_Field.Set_Error ("Ungültiges Datum");
      end;
      if Installed_At /= No_Time and then Removed_At /= No_Time
        and then Removed_At < Installed_At
      then
         Removed_At_Field.Set_Error ("Vor Einbaudatum");
      end if;
      if Building_Field.Has_Error or else Metertype_Field.Has_Error
        or else Number_Field.Has_Error or else Installed_At_Field.Has_Error
        or else Removed_At_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Parent.Open (Parent_Id);
         Metertype.Open (Metertype_Id);
         Item.Create (Parent, Metertype);
      else
         Item.Open (Editor_Id);
         if Item.Get_Building_Id /= Parent_Id then
            Building_Field.Set_Error ("Änderung nicht erlaubt");
         end if;
         if Item.Get_Metertype_Id /= Metertype_Id then
            Metertype_Field.Set_Error ("Änderung nicht erlaubt");
         end if;
         if Building_Field.Has_Error or else Metertype_Field.Has_Error then
            return False;
         end if;
      end if;
      Item.Set_Number (Number_Field.Get_Text);
      Item.Set_Installed_At (Installed_At);
      Item.Set_Removed_At (Removed_At);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Building_Meters.Building_Meter_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Gebäudezähler",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Zählernummer");
      Table.Add_Column ("Gebäude", 170);
      Table.Add_Column ("Zählertyp", 150);
      Table.Add_Column ("Einbau", 105);
      Table.Add_Column ("Ausbau", 105);
      Table.Add_Column ("Info", 160);
      Editor.Create (Parent, "Neuer Gebäudezähler", Perform'Access);
      Editor.Add_Selector (Building_Field, "Gebäude");
      Editor.Add_Selector (Metertype_Field, "Zählertyp");
      Editor.Add_Field (Number_Field, "Zählernummer");
      Editor.Add_Field (Installed_At_Field, "Einbaudatum (JJJJ-MM-TT)");
      Editor.Add_Field (Removed_At_Field, "Ausbaudatum (JJJJ-MM-TT)");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Building_Meters;
