with Ada.Command_Line;
with Ada.Directories;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Application.SQLite;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;
with IMO.Building_Meters; use IMO.Building_Meters;
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;
with IMO.Invoices;
with IMO.Tenants;
with IMO.Leases;
with IMO.Rents;
with IMO.Payments;
with IMO.Deposits;
with IMO.Billing;
with Test_GUI_Pages;

procedure Test_GUI_SQLite is
   Properties : Property_List_Type;
   Buildings : Building_List_Type;
   Units : Unit_List_Type;
   Metertypes : Metertype_List_Type;
   Building_Meters : Building_Meter_List_Type;
   Building_Readings : Building_Meter_Reading_List_Type;
   Unit_Meters : Unit_Meter_List_Type;
   Unit_Readings : Unit_Meter_Reading_List_Type;
   Invoices : IMO.Invoices.Invoice_List_Type;
   Tenants : IMO.Tenants.Tenant_List_Type;
   Leases : IMO.Leases.Lease_List_Type;
   Rents : IMO.Rents.Rent_List_Type;
   Payments : IMO.Payments.Payment_List_Type;
   Deposits : IMO.Deposits.Deposit_List_Type;
   Billing : IMO.Billing.Billing_List_Type;
begin
   if Ada.Command_Line.Argument_Count /= 1 then
      raise Program_Error with "Pass a fresh temporary database filename";
   end if;
   declare
      Filename : constant String := Ada.Command_Line.Argument (1);
   begin
      if Filename = "" or else Filename = ":memory:" or else Ada.Directories.Exists (Filename) then
         raise Program_Error with "The GUI SQLite test requires a new database file";
      end if;
      IMO.Application.SQLite.Initialize (Filename);
      Test_GUI_Pages;
      IMO.Application.Shutdown;

      IMO.Application.SQLite.Initialize (Filename);
      Properties.Load;
      Buildings.Load;
      Units.Load;
      Metertypes.Load;
      Building_Meters.Load;
      Building_Readings.Load;
      Unit_Meters.Load;
      Unit_Readings.Load;
      Invoices.Load;
      Tenants.Load;
      Leases.Load;
      Rents.Load;
      Payments.Load;
      Deposits.Load;
      Billing.Load;
      if Properties.Count /= 1 or else Buildings.Count /= 1 or else
        Units.Count /= 1 or else Metertypes.Count /= 1 or else
        Building_Meters.Count /= 1 or else Building_Readings.Count /= 1 or else
        Unit_Meters.Count /= 1 or else Unit_Readings.Count /= 1 or else Invoices.Count /= 1
        or else Tenants.Count /= 1 or else Leases.Count /= 1 or else Rents.Count /= 1
        or else Payments.Count /= 1 or else Deposits.Count /= 1 or else Billing.Count /= 1
      then
         raise Program_Error with "GUI test records were not persisted";
      end if;
      if not Invoices.First_Element.Allocatable then
         raise Program_Error with "GUI invoice flag was not persisted";
      end if;
      IMO.Application.Shutdown;
   end;
   Put_Line ("PASS: test_gui_sqlite");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_GUI_SQLite;
