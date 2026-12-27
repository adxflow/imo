with Ada.Calendar.Formatting;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Tenants;
with IMO.Leases;
with IMO.Rents;
with IMO.Payments;
with IMO.Deposits;
with IMO.Billing;

package body Rental_Test_Data is
   function Day (Value : String) return Time_Type is
     (Time_Type (Ada.Calendar.Formatting.Value (Value & " 00:00:00", Time_Zone => 0)));

   Jan : constant Time_Type := Day ("2026-01-01");
   Feb : constant Time_Type := Day ("2026-02-01");
   End_Jan : constant Time_Type := Day ("2026-01-31");
   Dec : constant Time_Type := Day ("2026-12-31");

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Exercise is
      P : Property_Type;
      B : Building_Type;
      U : Unit_Type;
      T, T2 : IMO.Tenants.Tenant_Type;
      L, L2, Invalid : IMO.Leases.Lease_Type;
      R, R2 : IMO.Rents.Rent_Type;
      Pay, Pay2 : IMO.Payments.Payment_Type;
      D, Refund, Invalid_Deposit : IMO.Deposits.Deposit_Type;
      Bill, Other_Bill : IMO.Billing.Billing_Type;
      Tenants : IMO.Tenants.Tenant_List_Type;
      Leases : IMO.Leases.Lease_List_Type;
      Rents : IMO.Rents.Rent_List_Type;
      Payments : IMO.Payments.Payment_List_Type;
      Deposits : IMO.Deposits.Deposit_List_Type;
      Bills : IMO.Billing.Billing_List_Type;
      Rent_Id : Id_Type;
   begin
      P.Create; P.Set_Name ("Rental property"); P.Save;
      B.Create (P); B.Set_Name ("Rental building"); B.Save;
      U.Create (B); U.Set_Name ("Apartment"); U.Set_Area (85.50); U.Save;
      T.Create;
      begin
         T.Save;
         raise Program_Error with "Tenant without name saved";
      exception
         when IMO.Data_Error => null;
      end;
      T.Set_Last_Name ("Muster"); T.Set_First_Name ("Max"); T.Set_Email ("example@example.invalid");
      T.Set_IBAN ("Test IBAN"); T.Save;
      T2.Create; T2.Set_Last_Name ("Second tenant"); T2.Save;
      L.Create (U, T);
      L.Set_Start_Date (Jan); L.Set_Base_Rent (850.00); L.Set_Service_Charges (200.00);
      L.Set_Deposit (2550.00); L.Save;
      Invalid.Create (U, T2); Invalid.Set_Start_Date (Feb);
      begin
         Invalid.Save;
         raise Program_Error with "Overlapping lease saved";
      exception
         when IMO.Data_Error => null;
      end;
      Check (Invalid.Get_Id = No_Id, "Failed lease save assigned identity");
      Leases.Load (T); Check (Leases.Count = 1, "Tenant filter");
      Leases.Load (U); Check (Leases.Count = 1, "Unit filter");
      -- Saved contract rates, not unsaved edits, supply new rent defaults.
      L.Set_Base_Rent (900.00);
      R.Create (L); R.Set_Month (Jan);
      Check (R.Get_Total = 1050.00, "Rent did not copy saved lease rates");
      R.Save; Rent_Id := R.Get_Id;
      L.Save;
      Rents.Load (L);
      Check (Rents.Count = 1 and then Rents.First_Element.Base_Rent = 850.00,
             "Changing contract rewrote historical rent");
      R2.Create (L); R2.Set_Month (Jan);
      begin
         R2.Save;
         raise Program_Error with "Duplicate monthly rent saved";
      exception
         when IMO.Data_Error => null;
      end;
      R2.Set_Month (Feb); R2.Save;
      Check (R2.Get_Total = 1100.00, "New rent used old contract rates");
      R2.Set_Month (Jan);
      begin
         R2.Save;
         raise Program_Error with "Saved rent month changed";
      exception
         when IMO.Data_Error => null;
      end;
      R2.Set_Month (Feb);
      R2.Delete;
      Check (R.Get_Id = Rent_Id, "Removing other rent changed identity");

      Pay.Create (L); Pay.Set_Date (Jan); Pay.Set_Amount (1000.00);
      Pay.Set_Reference ("January payment"); Pay.Save;
      Pay2.Create (L); Pay2.Set_Date (Feb); Pay2.Set_Amount (50.01);
      Pay2.Save;
      Payments.Load (L); Check (Payments.Count = 2, "Payment filter");
      Check (L.Get_Rent_Total = 1050.00 and L.Get_Payment_Total = 1050.01
             and L.Get_Balance = -0.01, "Exact rent credit calculation");
      Pay2.Set_Amount (49.99); Pay2.Save;
      Check (L.Get_Balance = 0.01, "Exact outstanding cent");

      D.Create (L); D.Set_Date (Jan); D.Set_Amount (850.00); D.Save;
      Refund.Create (L); Refund.Set_Date (Feb); Refund.Set_Amount (-50.25); Refund.Save;
      Invalid_Deposit.Create (L); Invalid_Deposit.Set_Date (Feb); Invalid_Deposit.Set_Amount (-800.00);
      begin
         Invalid_Deposit.Save;
         raise Program_Error with "Excess deposit refund accepted";
      exception
         when IMO.Data_Error => null;
      end;
      begin
         D.Delete;
         raise Program_Error with "Deposit deletion left negative balance";
      exception
         when IMO.Data_Error => null;
      end;
      Check (L.Get_Deposit_Balance = 799.75, "Deposit balance");
      Check (L.Get_Balance = 0.01, "Deposit affected rental balance");
      Deposits.Load (L); Check (Deposits.Count = 2, "Deposit filter");

      Bill.Create (L); Bill.Set_Start_Date (Jan); Bill.Set_End_Date (End_Jan);
      Bill.Set_Costs (175.00); Bill.Set_Prepayments (200.00); Bill.Save;
      Check (Bill.Get_Balance = -25.00, "Billing credit");
      Other_Bill.Create (L); Other_Bill.Set_Start_Date (Jan); Other_Bill.Set_End_Date (End_Jan);
      begin
         Other_Bill.Save;
         raise Program_Error with "Overlapping billing accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Bills.Load (L); Check (Bills.Count = 1, "Billing filter");
      -- Retain the former lease; a succeeding agreement starts next month.
      L.Set_End_Date (End_Jan); L.Save;
      L2.Create (U, T2); L2.Set_Start_Date (Feb); L2.Set_End_Date (Dec); L2.Save;
      Leases.Load (U); Check (Leases.Count = 2, "Tenant change lost previous lease");
      begin
         T.Delete;
         raise Program_Error with "Referenced tenant deleted";
      exception
         when IMO.Data_Error => null;
      end;
      begin
         U.Delete;
         raise Program_Error with "Leased unit deleted";
      exception
         when IMO.Data_Error => null;
      end;
      begin
         L.Delete;
         raise Program_Error with "Lease with financial history deleted";
      exception
         when IMO.Data_Error => null;
      end;
      L.Set_Start_Date (Day ("2026-01-02"));
      begin
         L.Save;
         raise Program_Error with "Lease date change excluded existing billing";
      exception
         when IMO.Data_Error => null;
      end;
      Tenants.Load; Check (Tenants.Count = 2, "Tenants list");
      Tenants.Clear; Check (Tenants.Is_Empty, "Clear did not clear local list");
      Verify;
   end Exercise;

   procedure Verify is
      T : IMO.Tenants.Tenant_Type;
      L : IMO.Leases.Lease_Type;
      R : IMO.Rents.Rent_Type;
      Pay : IMO.Payments.Payment_Type;
      D : IMO.Deposits.Deposit_Type;
      Bill : IMO.Billing.Billing_Type;
      Tenants : IMO.Tenants.Tenant_List_Type;
      Leases : IMO.Leases.Lease_List_Type;
      Rents : IMO.Rents.Rent_List_Type;
      Payments : IMO.Payments.Payment_List_Type;
      Deposits : IMO.Deposits.Deposit_List_Type;
      Bills : IMO.Billing.Billing_List_Type;
   begin
      Tenants.Load; Leases.Load; Rents.Load; Payments.Load; Deposits.Load; Bills.Load;
      Check (Tenants.Count = 2 and Leases.Count = 2 and Rents.Count = 1
             and Payments.Count = 2 and Deposits.Count = 2 and Bills.Count = 1,
             "Rental records missing");
      T.Open (Tenants.First_Element.Id);
      L.Open (Leases.First_Element.Id);
      R.Open (Rents.First_Element.Id);
      Pay.Open (Payments.First_Element.Id);
      D.Open (Deposits.Last_Element.Id);
      Bill.Open (Bills.First_Element.Id);
      Check (T.Get_Email = "example@example.invalid" and T.Get_IBAN = "Test IBAN",
             "Tenant fields lost");
      Check (L.Get_Tenant_Id = T.Get_Id and L.Get_Start_Date = Jan and L.Get_End_Date = End_Jan
             and L.Get_Base_Rent = 900.00 and L.Get_Balance = 0.01
             and L.Get_Deposit_Balance = 799.75, "Lease totals or dates lost");
      Check (R.Get_Month = Jan and R.Get_Total = 1050.00
             and Pay.Get_Reference = "January payment" and Pay.Get_Amount = 1000.00
             and D.Get_Amount = -50.25 and Bill.Get_Balance = -25.00,
             "Financial fields lost");
      Check (To_String (Tenants.First_Element.Last_Name) = "Muster", "Tenant record");
   end Verify;
end Rental_Test_Data;
