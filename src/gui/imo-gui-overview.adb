with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.GUI.Layout;
with NAT.GUI.Styles;
with NAT.GUI.Labels;
with NAT.GUI.Tables;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Overview is
   type Metric_Kind is (Property_Count, Building_Count, Unit_Count, Total_Area);
   type Total_Area_Type is delta 0.01 digits 18;

   Property_List : IMO.Properties.Property_List_Type;
   Building_List : IMO.Buildings.Building_List_Type;
   Unit_List : IMO.Units.Unit_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Metric_Rows : array (1 .. 2) of NAT.GUI.Panels.Panel_Type;
   Metric_Cards : array (Metric_Kind) of NAT.GUI.Panels.Panel_Type;
   Metric_Names, Metric_Values : array (Metric_Kind) of NAT.GUI.Labels.Label_Type;
   Overview_Title : NAT.GUI.Labels.Label_Type;
   Overview_Table : NAT.GUI.Tables.Table_Type;

   function Metric_Title (Kind : Metric_Kind) return String is
     (case Kind is
         when Property_Count => "Liegenschaften",
         when Building_Count => "Gebäude",
         when Unit_Count     => "Einheiten",
         when Total_Area     => "Gesamtfläche");

   function Format_Area (Value : Total_Area_Type) return String is
      Result : String :=
        Ada.Strings.Fixed.Trim (Total_Area_Type'Image (Value), Both);
   begin
      for C of Result loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return Result & " m²";
   end Format_Area;

   procedure Refresh is
      function Building_Name (Id : Id_Type) return String is
      begin
         for Item of Building_List loop
            if Item.Id = Id then
               return To_String (Item.Name) & " (#" & Image (Id) & ")";
            end if;
         end loop;
         return "#" & Image (Id);
      end Building_Name;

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

      Area : Total_Area_Type := 0.0;
   begin
      Property_List.Load;
      Building_List.Load;
      Unit_List.Load;
      Metric_Values (Property_Count).Set_Text (Image (Property_List.Count));
      Metric_Values (Building_Count).Set_Text (Image (Building_List.Count));
      Metric_Values (Unit_Count).Set_Text (Image (Unit_List.Count));
      Overview_Table.Clear;
      for Item of Unit_List loop
         Area := Area + Total_Area_Type (Item.Area);
         Overview_Table.Add_Row
           ((Item.Name, Text (Building_Name (Item.Building_Id)),
             Text (Area_Image (Item.Area) & " m²"), Text (Image (Item.Floor))));
      end loop;
      Metric_Values (Total_Area).Set_Text (Format_Area (Area));
   end Refresh;

   procedure Create_Metric (Kind : Metric_Kind; Row : Positive) is
   begin
      Metric_Cards (Kind).Create (Metric_Rows (Row));
      Metric_Cards (Kind).Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 6);
      Style_Card (Metric_Cards (Kind));
      Metric_Names (Kind).Create (Metric_Cards (Kind), Metric_Title (Kind));
      Style_Label (Metric_Names (Kind), Muted);
      Metric_Values (Kind).Create (Metric_Cards (Kind), "0");
      Metric_Values (Kind).Set_Font_Size (24);
      Metric_Values (Kind).Set_Font_Weight (NAT.GUI.Styles.Bold);
      Style_Label (Metric_Values (Kind), Navy);
   end Create_Metric;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      for Row in Metric_Rows'Range loop
         Metric_Rows (Row).Create (Parent, Expand => False);
         Metric_Rows (Row).Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 12);
      end loop;
      Create_Metric (Property_Count, 1);
      Create_Metric (Building_Count, 1);
      Create_Metric (Unit_Count, 2);
      Create_Metric (Total_Area, 2);

      Table_Card.Create (Parent);
      Table_Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Table_Card);
      Overview_Title.Create (Table_Card, "Einheitenübersicht");
      Overview_Title.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Style_Label (Overview_Title, Navy);
      Overview_Table.Create (Table_Card);
      Style_Table (Overview_Table);
      Overview_Table.Add_Column ("Einheit", 240);
      Overview_Table.Add_Column ("Gebäude", 240);
      Overview_Table.Add_Column ("Fläche", 150);
      Overview_Table.Add_Column ("Geschoss", 100);
      Refresh;
   end Build;

end IMO.GUI.Overview;
