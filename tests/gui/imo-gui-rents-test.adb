with Ada.Calendar.Formatting;
with IMO.Types; use IMO.Types;
with IMO.Buildings;
with IMO.Units;
with IMO.Tenants;
with IMO.Leases;
with IMO.Rents;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Rents.Test is
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Exercise (Parent : in out NAT.GUI.Panels.Panel_Type) is
      Buildings : IMO.Buildings.Building_List_Type;
      Tenants : IMO.Tenants.Tenant_List_Type;
      Existing_Rents : IMO.Rents.Rent_List_Type;
      Building : IMO.Buildings.Building_Type;
      Tenant : IMO.Tenants.Tenant_Type;
      Second_Unit, Empty_Unit : IMO.Units.Unit_Type;
      Second_Lease, Empty_Lease : IMO.Leases.Lease_Type;
      Second_Rent, Later_Rent : IMO.Rents.Rent_Type;
      Later_Month : constant Time_Type :=
        Time_Type (Ada.Calendar.Formatting.Value
          ("2027-01-01 00:00:00", Time_Zone => 0));

      procedure Select_Filter (Row : Positive) is
      begin
         Lease_Filter.Set_Selected (Row);
         -- Programmatic setters are silent; simulate the user event.
         Lease_Filter.On_Change;
      end Select_Filter;

      procedure Select_Year (Row : Positive) is
      begin
         Year_Filter.Set_Selected (Row);
         Year_Filter.On_Change;
      end Select_Year;
   begin
      Buildings.Load;
      Tenants.Load;
      Existing_Rents.Load;
      Check (Existing_Rents.Count = 1, "Expected seeded rent");
      Building.Open (Buildings.First_Element.Id);
      Tenant.Open (Tenants.First_Element.Id);

      Second_Unit.Create (Building);
      Second_Unit.Set_Name ("Second rental unit");
      Second_Unit.Set_Area (50.0);
      Second_Unit.Save;
      Second_Lease.Create (Second_Unit, Tenant);
      Second_Lease.Set_Start_Date (Existing_Rents.First_Element.Month);
      Second_Lease.Set_Base_Rent (500.00);
      Second_Lease.Save;
      Second_Rent.Create (Second_Lease);
      Second_Rent.Set_Month (Existing_Rents.First_Element.Month);
      Second_Rent.Save;
      Later_Rent.Create (Second_Lease);
      Later_Rent.Set_Month (Later_Month);
      Later_Rent.Save;

      Empty_Unit.Create (Building);
      Empty_Unit.Set_Name ("Empty rental unit");
      Empty_Unit.Set_Area (40.0);
      Empty_Unit.Save;
      Empty_Lease.Create (Empty_Unit, Tenant);
      Empty_Lease.Set_Start_Date (Existing_Rents.First_Element.Month);
      Empty_Lease.Save;

      Build (Parent);
      Check (Lease_Filter.Get_Selected = 1 and then
             Year_Filter.Get_Selected = 1 and then Table.Row_Count = 3,
             "All rents displayed by default");

      -- Years are distinct, oldest first, and combine with the lease filter.
      Select_Year (3);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Later_Rent.Get_Id),
             "Newest year across all leases");
      Select_Year (2);
      Check (Table.Row_Count = 2, "Older year across all leases");
      Select_Year (3);
      Select_Filter (2);
      Check (Table.Row_Count = 0, "Lease without rents in selected year");
      Select_Filter (3);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Later_Rent.Get_Id),
             "Selected lease and newest year");
      Select_Year (1);
      Check (Table.Row_Count = 2, "All years for selected lease");
      Select_Year (2);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Second_Rent.Get_Id),
             "Selected lease and older year");
      Table.Select_Row (1);
      Table.On_Select;
      Check (Editor_Id = Second_Rent.Get_Id, "Combined filter row identity");
      Refresh;
      Check (Lease_Filter.Get_Selected = 3 and then
             Year_Filter.Get_Selected = 2 and then Table.Row_Count = 1,
             "Both filters retained on refresh");
      Select_Year (3);
      Later_Rent.Delete;
      Refresh;
      Check (Lease_Filter.Get_Selected = 3 and then
             Year_Filter.Get_Selected = 1 and then Table.Row_Count = 1,
             "Removed year falls back to all years for selected lease");

      Select_Filter (2);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Existing_Rents.First_Element.Id),
             "First lease filter");
      Select_Filter (3);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Second_Rent.Get_Id),
             "Second lease filter");
      Table.Select_Row (1);
      Table.On_Select;
      Check (Editor_Id = Second_Rent.Get_Id,
             "Filtered row must load the correct rent into the editor");
      Refresh;
      Check (Lease_Filter.Get_Selected = 3 and then Table.Row_Count = 1
             and then Editor_Id = No_Id,
             "Refresh preserves filter and resets editor");

      -- A filter with no rents must not leave the previous editor selected.
      Table.Select_Row (1);
      Table.On_Select;
      Select_Filter (4);
      Check (Table.Row_Count = 0 and then Editor_Id = No_Id
             and then Table.Selected_Row = 0, "Empty lease filter");
      Empty_Lease.Delete;
      Refresh;
      Check (Lease_Filter.Get_Selected = 1 and then Table.Row_Count = 2,
             "Deleted lease filter falls back to all rents");

      Select_Filter (3);
      Second_Rent.Delete;
      Refresh;
      Check (Lease_Filter.Get_Selected = 3 and then Table.Row_Count = 0,
             "Filter retained after deleting its last rent");
      Select_Filter (1);
      Check (Table.Row_Count = 1 and then
             Table.Get_Cell (1, 1) = Image (Existing_Rents.First_Element.Id),
             "Switching back to all rents");
      -- Remove test-only records for the SQLite persistence assertions.
      Second_Lease.Delete;
      Second_Unit.Delete;
      Empty_Unit.Delete;
      Refresh;
   end Exercise;
end IMO.GUI.Rents.Test;
