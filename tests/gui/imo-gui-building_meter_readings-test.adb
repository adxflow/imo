with Ada.Calendar.Formatting;
with IMO.Types; use IMO.Types;
with IMO.Buildings;
with IMO.Metertypes;
with IMO.Building_Meters;
with IMO.Building_Meter_Readings;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Building_Meter_Readings.Test is
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Exercise (Parent : in out NAT.GUI.Panels.Panel_Type) is
      Buildings : IMO.Buildings.Building_List_Type;
      Metertypes : IMO.Metertypes.Metertype_List_Type;
      Existing_Readings : IMO.Building_Meter_Readings.Building_Meter_Reading_List_Type;
      Building : IMO.Buildings.Building_Type;
      Kind : IMO.Metertypes.Metertype_Type;
      Second_Meter, Empty_Meter : IMO.Building_Meters.Building_Meter_Type;
      Second_Reading, Later_Reading : IMO.Building_Meter_Readings.Building_Meter_Reading_Type;
      Later_Date : constant Time_Type :=
        Time_Type (Ada.Calendar.Formatting.Value
          ("2027-01-01 00:00:00", Time_Zone => 0));

      procedure Select_Meter (Row : Positive) is
      begin
         Meter_Filter.Set_Selected (Row);
         Meter_Filter.On_Change;
      end Select_Meter;

      procedure Select_Year (Row : Positive) is
      begin
         Year_Filter.Set_Selected (Row);
         Year_Filter.On_Change;
      end Select_Year;
   begin
      Buildings.Load;
      Metertypes.Load;
      Existing_Readings.Load;
      Check (Existing_Readings.Count = 1, "Expected seeded building meter reading");
      Building.Open (Buildings.First_Element.Id);
      Kind.Open (Metertypes.First_Element.Id);

      Second_Meter.Create (Building, Kind);
      Second_Meter.Set_Number ("B-2");
      Second_Meter.Set_Installed_At (Existing_Readings.First_Element.Date);
      Second_Meter.Save;
      Second_Reading.Create (Second_Meter);
      Second_Reading.Set_Date (Existing_Readings.First_Element.Date);
      Second_Reading.Set_Value (12.50);
      Second_Reading.Save;
      Later_Reading.Create (Second_Meter);
      Later_Reading.Set_Date (Later_Date);
      Later_Reading.Set_Value (20.50);
      Later_Reading.Save;

      Empty_Meter.Create (Building, Kind);
      Empty_Meter.Set_Number ("B-empty");
      Empty_Meter.Set_Installed_At (Existing_Readings.First_Element.Date);
      Empty_Meter.Save;

      Build (Parent);
      Check (Meter_Filter.Get_Selected = 1 and then
             Year_Filter.Get_Selected = 1 and then Table.Row_Count = 3,
             "All building meter readings displayed by default");

      Select_Year (3);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Later_Reading.Get_Id),
             "Newest year across all meters");
      Select_Year (2);
      Check (Table.Row_Count = 2, "Older year across all meters");
      Select_Year (3);
      Select_Meter (2);
      Check (Table.Row_Count = 0, "First meter has no readings in selected year");
      Select_Meter (3);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Later_Reading.Get_Id)
             and then Meter_Field.Get_Id = Second_Meter.Get_Id,
             "Combined filter and new editor meter");

      -- The duplicate is hidden by the year filter, but must still be rejected.
      Date_Field.Set_Text (Date_Image (Second_Reading.Get_Date));
      Value_Field.Set_Text ("12.50");
      Check (not Save_Entity and then Date_Field.Has_Error,
             "Duplicate outside the visible year must be rejected");

      Select_Year (1);
      Check (Table.Row_Count = 2, "All years for selected meter");
      Select_Year (2);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Second_Reading.Get_Id),
             "Selected meter and older year");
      Table.Select_Row (1);
      Table.On_Select;
      Check (Editor_Id = Second_Reading.Get_Id, "Filtered reading editor identity");
      Refresh;
      Check (Meter_Filter.Get_Selected = 3 and then
             Year_Filter.Get_Selected = 2 and then Table.Row_Count = 1
             and then Editor_Id = No_Id, "Both filters retained on refresh");

      Select_Year (3);
      Later_Reading.Delete;
      Refresh;
      Check (Meter_Filter.Get_Selected = 3 and then
             Year_Filter.Get_Selected = 1 and then Table.Row_Count = 1,
             "Removed year falls back to all years for selected meter");
      Table.Select_Row (1);
      Table.On_Select;
      Select_Meter (4);
      Check (Table.Row_Count = 0 and then Editor_Id = No_Id
             and then Table.Selected_Row = 0, "Empty meter clears table and editor");
      Empty_Meter.Delete;
      Refresh;
      Check (Meter_Filter.Get_Selected = 1 and then Table.Row_Count = 2,
             "Deleted meter falls back to all meters");

      Select_Meter (3);
      Second_Reading.Delete;
      Refresh;
      Check (Meter_Filter.Get_Selected = 3 and then Table.Row_Count = 0,
             "Filter retained after deleting the last reading");
      Select_Meter (1);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Existing_Readings.First_Element.Id),
             "Switching back to all readings");
      -- Remove test-only records for the SQLite persistence assertions.
      Second_Meter.Delete;
      Refresh;
   end Exercise;
end IMO.GUI.Building_Meter_Readings.Test;
