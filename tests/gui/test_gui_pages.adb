with Ada.Calendar.Formatting;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;
with IMO.Building_Meters; use IMO.Building_Meters;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;
with IMO.Invoices;
with IMO.GUI.Invoices;
with IMO.Tenants;
with IMO.GUI.Tenants;
with IMO.Leases;
with IMO.GUI.Leases;
with IMO.Rents;
with IMO.GUI.Rents;
with IMO.GUI.Rents.Test;
with IMO.Payments;
with IMO.GUI.Payments;
with IMO.Deposits;
with IMO.GUI.Deposits;
with IMO.Billing;
with IMO.GUI.Billing;
with IMO.Bank_Accounts;
with IMO.Bank_Transactions;
with IMO.GUI.Bank_Accounts;
with IMO.GUI.Bank_Transactions;
with IMO.GUI.Bank_Import;
with NAT.GUI.Application;
with NAT.GUI.Buttons;
with NAT.GUI.Checkboxes;
with NAT.GUI.Layout;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with IMO.GUI.Overview;
with IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor.Test;
with IMO.GUI.Components.Utils;
with IMO.GUI.Components.Selector;
with IMO.GUI.Properties;
with IMO.GUI.Buildings;
with IMO.GUI.Units;
with IMO.GUI.Metertypes;
with IMO.GUI.Building_Meters;
with IMO.GUI.Unit_Meters;
with IMO.GUI.Building_Meter_Readings;
with IMO.GUI.Building_Meter_Readings.Test;
with IMO.GUI.Unit_Meter_Readings;
with IMO.GUI.Unit_Meter_Readings.Test;

procedure Test_GUI_Pages is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Field : IMO.GUI.Components.Field.Entry_Field_Type;
   Choice : IMO.GUI.Components.Selector.Selector_Field_Type;
   Allocatable : NAT.GUI.Checkboxes.Checkbox_Type;
   New_Invoice_Button, New_Payment_Button : NAT.GUI.Buttons.Button_Type;

   procedure Build_Bank_Page (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      IMO.GUI.Bank_Transactions.Build (Parent, New_Invoice_Button, New_Payment_Button);
   end Build_Bank_Page;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Seed is
      Property : Property_Type;
      Building : Building_Type;
      Unit : Unit_Type;
      Kind : Metertype_Type;
      BM : Building_Meter_Type;
      UM : Unit_Meter_Type;
      BR : Building_Meter_Reading_Type;
      UR : Unit_Meter_Reading_Type;
      Invoice : IMO.Invoices.Invoice_Type;
      Tenant : IMO.Tenants.Tenant_Type;
      Lease : IMO.Leases.Lease_Type;
      Rent : IMO.Rents.Rent_Type;
      Payment : IMO.Payments.Payment_Type;
      Deposit : IMO.Deposits.Deposit_Type;
      Bill : IMO.Billing.Billing_Type;
      Bank : IMO.Bank_Accounts.Bank_Account_Type;
      Transaction : IMO.Bank_Transactions.Bank_Transaction_Type;
      Date : constant Time_Type :=
        Time_Type (Ada.Calendar.Formatting.Value
          ("2026-01-01 00:00:00", Time_Zone => 0));
   begin
      Property.Create;
      Property.Set_Name ("Example property");
      Property.Save;
      Building.Create (Property);
      Building.Set_Name ("Example building");
      Building.Save;
      Unit.Create (Building);
      Unit.Set_Name ("Example unit");
      Unit.Set_Area (85.50);
      Unit.Save;
      Kind.Create;
      Kind.Set_Name ("Water");
      Kind.Set_Unit ("m3");
      Kind.Save;
      BM.Create (Building, Kind);
      BM.Set_Number ("B-1");
      BM.Set_Installed_At (Date);
      BM.Save;
      UM.Create (Unit, Kind);
      UM.Set_Number ("U-1");
      UM.Set_Installed_At (Date);
      UM.Save;
      BR.Create (BM);
      BR.Set_Date (Date);
      BR.Set_Value (10.5);
      BR.Save;
      UR.Create (UM);
      UR.Set_Date (Date);
      UR.Set_Value (4.25);
      UR.Save;
      Invoice.Create (Building);
      Invoice.Set_Number ("RE-001");
      Invoice.Set_Supplier ("Example supplier");
      Invoice.Set_Date (Date);
      Invoice.Set_Amount (123.45);
      Invoice.Set_Allocatable (True);
      Invoice.Save;
      Tenant.Create; Tenant.Set_Last_Name ("Example tenant"); Tenant.Save;
      Lease.Create (Unit, Tenant); Lease.Set_Start_Date (Date);
      Lease.Set_Base_Rent (850.00); Lease.Set_Service_Charges (200.00); Lease.Save;
      Rent.Create (Lease); Rent.Set_Month (Date); Rent.Save;
      Payment.Create (Lease); Payment.Set_Date (Date); Payment.Set_Amount (1000.00); Payment.Save;
      Deposit.Create (Lease); Deposit.Set_Date (Date); Deposit.Set_Amount (850.00); Deposit.Save;
      Bill.Create (Lease); Bill.Set_Start_Date (Date); Bill.Set_End_Date (Date);
      Bill.Set_Costs (100.00); Bill.Set_Prepayments (200.00); Bill.Save;
      Bank.Create; Bank.Set_Name ("Test bank"); Bank.Set_IBAN ("DE89370400440532013000"); Bank.Save;
      Transaction.Create (Bank); Transaction.Set_Booking_Date (Date); Transaction.Set_Value_Date (Date);
      Transaction.Set_Amount (-123.45); Transaction.Save;
   end Seed;

   procedure Check_Page
     (Build : not null access procedure (Parent : in out NAT.GUI.Panels.Panel_Type);
      Refresh : not null access procedure) is
   begin
      -- Navigate to the same page twice: its controls must be reusable.
      for Pass in 1 .. 2 loop
         Panel.Create (Window);
         Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
         Check (Panel.Is_Alive, "page panel created" & Integer'Image (Pass));
         Build.all (Panel);
         Refresh.all;
         Panel.Destroy;
      end loop;
   end Check_Page;

begin
   Check (IMO.GUI.Components.Utils.Parse_Money ("123,45") = 123.45, "Comma amount");
   Check (IMO.GUI.Components.Utils.Parse_Money ("-50,25", Allow_Negative => True) = -50.25,
          "Signed deposit refund");
   Check (IMO.GUI.Components.Utils.Parse_Money ("+850", Allow_Negative => True) = 850.00,
          "Signed deposit receipt");
   begin
      declare
         Invalid : constant Amount_Type := IMO.GUI.Components.Utils.Parse_Money ("12,345");
         pragma Unreferenced (Invalid);
      begin
         raise Program_Error with "Sub-cent amount accepted";
      end;
   exception
      when Constraint_Error => null;
   end;
   Seed;
   App.Create;
   Window.Create (App, "IMO GUI test", 1000, 700);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
   Field.Create (Panel, "Name");
   Field.Set_Text ("Sample");
   Field.Set_Error ("Pflichtfeld");
   Check (Field.Has_Error and then Field.Get_Text = "Sample", "field error preserves text");
   Field.Clear_Error;
   Check (not Field.Has_Error and then Field.Get_Text = "Sample", "field error cleared");

   Allocatable.Create (Panel, "Umlagefähig");
   Check (not Allocatable.Is_Checked, "Checkbox defaults to false");
   Allocatable.Set_Checked (True);
   Check (Allocatable.Is_Checked, "Checkbox accepts true");
   Allocatable.Set_Checked (False);
   Check (not Allocatable.Is_Checked, "Checkbox accepts false");

   Choice.Create (Panel, "Owner");
   Check (Choice.Count = 0 and Choice.Get_Id = No_Id, "empty selector");
   Choice.Add_Item (17, "First");
   Choice.Select_Only_Item;
   Check (Choice.Get_Id = 17, "single item selected");
   Choice.Add_Item (42, "Second");
   begin
      Choice.Add_Item (42, "Duplicate");
      raise Program_Error with "duplicate selector ID accepted";
   exception
      when Constraint_Error => null;
   end;
   begin
      Choice.Add_Item (No_Id, "Invalid");
      raise Program_Error with "empty selector ID accepted";
   exception
      when Constraint_Error => null;
   end;
   Check (Choice.Count = 2, "rejected entries leave the mapping unchanged");
   Choice.Set_Id (42);
   Check (Choice.Get_Id = 42 and Choice.Get_Caption (17) = "First",
          "identity distinct from row index");
   Choice.Set_Error ("Bitte auswählen");
   Check (Choice.Has_Error and Choice.Get_Id = 42, "selector error preserves choice");
   Choice.Clear_Error;
   Check (not Choice.Has_Error, "selector error cleared");
   Choice.Set_Id (99);
   Check (Choice.Get_Id = No_Id, "unknown identity clears selection");
   Choice.Select_Only_Item;
   Check (Choice.Get_Id = No_Id, "multiple items do not auto-select");
   Choice.Set_Id (17);
   Choice.Clear;
   Check (Choice.Count = 0 and Choice.Get_Id = No_Id, "selector clear");
   Choice.Add_Item (73, "Rebuild");
   Choice.Select_Only_Item;
   Check (Choice.Get_Id = 73, "new mapping after clearing");
   IMO.GUI.Components.Editor.Test.Exercise (Panel);
   Panel.Destroy;
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
   Field.Create (Panel, "New name");
   Choice.Create (Panel, "New selector");
   Allocatable.Create (Panel, "Umlagefähig");
   Check (not Allocatable.Is_Checked, "Checkbox recreated with default false");
   Check (not Field.Has_Error and Field.Get_Text = "", "field recreated");
   Check (Choice.Count = 0 and Choice.Get_Id = No_Id, "selector recreated");
   Panel.Destroy;

   Check_Page (IMO.GUI.Overview.Build'Access, IMO.GUI.Overview.Refresh'Access);
   Check_Page (IMO.GUI.Properties.Build'Access, IMO.GUI.Properties.Refresh'Access);
   Check_Page (IMO.GUI.Buildings.Build'Access, IMO.GUI.Buildings.Refresh'Access);
   Check_Page (IMO.GUI.Units.Build'Access, IMO.GUI.Units.Refresh'Access);
   Check_Page (IMO.GUI.Metertypes.Build'Access, IMO.GUI.Metertypes.Refresh'Access);
   Check_Page (IMO.GUI.Building_Meters.Build'Access, IMO.GUI.Building_Meters.Refresh'Access);
   Check_Page (IMO.GUI.Unit_Meters.Build'Access, IMO.GUI.Unit_Meters.Refresh'Access);
   Check_Page (IMO.GUI.Building_Meter_Readings.Build'Access, IMO.GUI.Building_Meter_Readings.Refresh'Access);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
   IMO.GUI.Building_Meter_Readings.Test.Exercise (Panel);
   Panel.Destroy;
   Check_Page (IMO.GUI.Unit_Meter_Readings.Build'Access, IMO.GUI.Unit_Meter_Readings.Refresh'Access);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
   IMO.GUI.Unit_Meter_Readings.Test.Exercise (Panel);
   Panel.Destroy;
   Check_Page (IMO.GUI.Invoices.Build'Access, IMO.GUI.Invoices.Refresh'Access);
   Check_Page (IMO.GUI.Tenants.Build'Access, IMO.GUI.Tenants.Refresh'Access);
   Check_Page (IMO.GUI.Leases.Build'Access, IMO.GUI.Leases.Refresh'Access);
   Check_Page (IMO.GUI.Rents.Build'Access, IMO.GUI.Rents.Refresh'Access);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 0);
   IMO.GUI.Rents.Test.Exercise (Panel);
   Panel.Destroy;
   Check_Page (IMO.GUI.Payments.Build'Access, IMO.GUI.Payments.Refresh'Access);
   Check_Page (IMO.GUI.Deposits.Build'Access, IMO.GUI.Deposits.Refresh'Access);
   Check_Page (IMO.GUI.Billing.Build'Access, IMO.GUI.Billing.Refresh'Access);
   Check_Page (IMO.GUI.Bank_Accounts.Build'Access, IMO.GUI.Bank_Accounts.Refresh'Access);
   Check_Page (Build_Bank_Page'Access, IMO.GUI.Bank_Transactions.Refresh'Access);
   Check_Page (IMO.GUI.Bank_Import.Build'Access, IMO.GUI.Bank_Import.Refresh'Access);
   Window.Destroy;
exception
   when others =>
      if Window.Is_Alive then
         Window.Destroy;
      end if;
      raise;
end Test_GUI_Pages;
