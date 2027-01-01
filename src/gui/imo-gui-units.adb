with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Units;
with IMO.Buildings;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Units is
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
         if C = ',' then
            C := '.';
         end if;
      end loop;
      return IMO.Units.Area_Type'Value (S);
   end Parse_Area;

   Items : IMO.Units.Unit_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Building_Field : Selector_Field_Type;
   Name_Field : Entry_Field_Type;
   Area_Field : Entry_Field_Type;
   Floor_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Building_Field.Clear_Error;
      Name_Field.Clear_Error;
      Area_Field.Clear_Error;
      Floor_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neue Einheit");
      Table.Select_Row (0);
      Name_Field.Set_Text ("");
      Area_Field.Set_Text ("");
      Floor_Field.Set_Text ("0");
      Info_Field.Set_Text ("");
      Building_Field.Select_Only_Item;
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
         Item : constant IMO.Units.Unit_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Einheit #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Name_Field.Set_Text (To_String (Item.Name));
         Area_Field.Set_Text (Area_Image (Item.Area));
         Floor_Field.Set_Text (Image (Item.Floor));
         Info_Field.Set_Text (To_String (Item.Info));
         Building_Field.Set_Id (Item.Building_Id);
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Units.Unit_List_Type;
      Building_List : IMO.Buildings.Building_List_Type;
   begin
      New_Items.Load;
      Building_List.Load;
      Items := New_Items;
      Building_Field.Clear;
      for Item of Building_List loop
         Building_Field.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Name,
                         Text (Building_Field.Get_Caption (Item.Building_Id)),
                         Text (Area_Image (Item.Area)),
                         Text (Image (Item.Floor)),
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Units.Unit_Type;
      Parent : IMO.Buildings.Building_Type;
      Parent_Id : constant Id_Type := Building_Field.Get_Id;
      Area : IMO.Units.Area_Type := 0.0;
      Floor : Integer := 0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Parent_Id = No_Id then
         Building_Field.Set_Error ("Bitte auswählen");
      end if;
      if Ada.Strings.Fixed.Trim (Name_Field.Get_Text, Both) = "" then
         Name_Field.Set_Error ("Pflichtfeld");
      end if;
      begin
         Area := Parse_Area (Area_Field.Get_Text);
         if Area <= 0.0 then
            Area_Field.Set_Error ("Muss größer als 0 sein");
         end if;
      exception
         when Constraint_Error =>
            Area_Field.Set_Error ("Ungültige Zahl");
      end;
      begin
         Floor := Integer'Value (Floor_Field.Get_Text);
      exception
         when Constraint_Error =>
            Floor_Field.Set_Error ("Ganze Zahl erforderlich");
      end;
      if Parent_Id /= No_Id and then Editor_Id /= No_Id then
         for Record_Item of Items loop
            if Record_Item.Id = Editor_Id and then Record_Item.Building_Id /= Parent_Id then
               Building_Field.Set_Error ("Änderung nicht erlaubt");
               exit;
            end if;
         end loop;
      end if;
      if Building_Field.Has_Error or else Name_Field.Has_Error
        or else Area_Field.Has_Error or else Floor_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Parent.Open (Parent_Id);
         Item.Create (Parent);
      else
         Item.Open (Editor_Id);
         if Item.Get_Building_Id /= Parent_Id then
            Building_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      Item.Set_Name (Name_Field.Get_Text);
      Item.Set_Area (Area);
      Item.Set_Floor (Floor);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Units.Unit_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Einheit",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Bezeichnung");
      Table.Add_Column ("Gebäude", 230);
      Table.Add_Column ("Fläche (m²)", 130);
      Table.Add_Column ("Geschoss", 100);
      Table.Add_Column ("Info", 200);
      Editor.Create (Parent, "Neue Einheit", Perform'Access);
      Editor.Add_Selector (Building_Field, "Gebäude");
      Editor.Add_Field (Name_Field, "Bezeichnung");
      Editor.Add_Field (Area_Field, "Fläche (m²)");
      Editor.Add_Field (Floor_Field, "Geschoss");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Units;
