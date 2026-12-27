with Ada.Calendar.Formatting;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Tenants;
with IMO.Leases;
with IMO.Rents;
with IMO.Payments;

procedure Rental is
   P : Property_Type;
   B : Building_Type;
   U : Unit_Type;
   Tenant : IMO.Tenants.Tenant_Type;
   Lease : IMO.Leases.Lease_Type;
   Rent : IMO.Rents.Rent_Type;
   Payment : IMO.Payments.Payment_Type;
   Start_Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-01-01 00:00:00", Time_Zone => 0));
begin
   IMO.Application.Initialize;
   P.Create; P.Set_Name ("Example property"); P.Save;
   B.Create (P); B.Set_Name ("Main building"); B.Save;
   U.Create (B); U.Set_Name ("Apartment"); U.Set_Area (85.50); U.Save;
   Tenant.Create; Tenant.Set_First_Name ("Max"); Tenant.Set_Last_Name ("Muster"); Tenant.Save;
   Lease.Create (U, Tenant);
   Lease.Set_Start_Date (Start_Date);
   Lease.Set_Base_Rent (850.00);
   Lease.Set_Service_Charges (200.00);
   Lease.Save;

   Rent.Create (Lease);
   Rent.Set_Month (Start_Date);
   Rent.Save;
   Payment.Create (Lease);
   Payment.Set_Date (Start_Date);
   Payment.Set_Amount (1000.00);
   Payment.Save;

   Put_Line ("Soll:" & Amount_Type'Image (Lease.Get_Rent_Total));
   Put_Line ("Ist:" & Amount_Type'Image (Lease.Get_Payment_Total));
   Put_Line ("Offen:" & Amount_Type'Image (Lease.Get_Balance));
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Rental;
