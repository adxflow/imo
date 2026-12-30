with IMO.Database.Rent;
with IMO.Database.Billing;
with IMO.Database.Lease;
with IMO.Database.Payment;
with IMO.Database.Deposit;
with Ada.Calendar;
with Ada.Calendar.Formatting;
with IMO.Core.Units;
with IMO.Core.Tenants;

package body IMO.Core.Leases is

   package F renames Ada.Calendar.Formatting;

   procedure Require_Date (Value : Time_Type) is
   begin
      if Value = No_Time then
         raise Data_Error with "Date is required";
      end if;
      declare
         S : constant String := F.Image (Ada.Calendar.Time (Value), Time_Zone => 0);
      begin
         if Value /= Time_Type (F.Value (S (1 .. 10) & " 00:00:00", Time_Zone => 0)) then
            raise Data_Error with "Use a calendar date at midnight UTC";
         end if;
      end;
   end Require_Date;

   function Month_Start (Value : Time_Type) return Time_Type is
      S : constant String := F.Image (Ada.Calendar.Time (Value), Time_Zone => 0);
   begin
      return Time_Type (F.Value (S (1 .. 7) & "-01 00:00:00", Time_Zone => 0));
   end Month_Start;

   function Covers_Month (Item : Lease_Record_Type; Month : Time_Type) return Boolean is
     (Month >= Month_Start (Item.Start_Date) and then
        (Item.End_Date = No_Time or else Month <= Month_Start (Item.End_Date)));

   function Covers_Period (Item : Lease_Record_Type; Start_Date, End_Date : Time_Type) return Boolean is
     (Start_Date >= Item.Start_Date and then
        (Item.End_Date = No_Time or else End_Date <= Item.End_Date));

   procedure Save_Lease (Item : in out Lease_Record_Type) is
   begin
      Units.Require_Unit (Item.Unit_Id);
      Tenants.Require_Tenant (Item.Tenant_Id);
      if Item.Id /= No_Id and then Get_Lease (Item.Id).Unit_Id /= Item.Unit_Id then
         raise Data_Error with "Lease cannot be moved to another Unit";
      end if;
      if Item.Id /= No_Id and then Get_Lease (Item.Id).Tenant_Id /= Item.Tenant_Id then
         raise Data_Error with "Lease cannot be moved to another Tenant";
      end if;
      Require_Date (Item.Start_Date);
      if Item.End_Date /= No_Time then
         Require_Date (Item.End_Date);
         if Item.End_Date < Item.Start_Date then
            raise Data_Error with "Lease end date precedes start date";
         end if;
      end if;
      if Item.Base_Rent < 0.0 or else Item.Service_Charges < 0.0 or else Item.Deposit < 0.0 then
         raise Data_Error with "Lease amounts must be nonnegative";
      end if;
      if Item.Base_Rent > Amount_Type'Last - Item.Service_Charges then
         raise Data_Error with "Lease monthly total exceeds amount range";
      end if;
      -- Both endpoints are inclusive; No_Time means no end date.
      for Other of Get_Lease_List loop
         if Other.Id /= Item.Id and then Other.Unit_Id = Item.Unit_Id
           and then (Other.End_Date = No_Time or else Item.Start_Date <= Other.End_Date)
           and then (Item.End_Date = No_Time or else Other.Start_Date <= Item.End_Date)
         then
            raise Data_Error with "Lease overlaps another lease for this unit";
         end if;
      end loop;
      if Item.Id /= No_Id then
         for Rent of IMO.Database.Rent.Get_List loop
            if Rent.Lease_Id = Item.Id and then not Covers_Month (Item, Rent.Month) then
               raise Data_Error with "Lease dates exclude an existing rent";
            end if;
         end loop;
         for Bill of IMO.Database.Billing.Get_List loop
            if Bill.Lease_Id = Item.Id and then
              not Covers_Period (Item, Bill.Start_Date, Bill.End_Date)
            then
               raise Data_Error with "Lease dates exclude an existing billing period";
            end if;
         end loop;
      end if;
      IMO.Database.Lease.Save (Item);
   end Save_Lease;

   function Get_Lease (Id : Id_Type) return Lease_Record_Type is
     (IMO.Database.Lease.Get (Id));

   procedure Require_Lease (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Lease must be saved first";
      end if;
      if Get_Lease (Id).Id /= Id then
         raise Data_Error with "Invalid Lease identity";
      end if;
   end Require_Lease;

   procedure Delete_Lease (Id : Id_Type) is
   begin
      Require_Lease (Id);
      for Value of IMO.Database.Rent.Get_List loop
         if Value.Lease_Id = Id then
            raise Data_Error with "Lease still contains rents";
         end if;
      end loop;
      for Value of IMO.Database.Payment.Get_List loop
         if Value.Lease_Id = Id then
            raise Data_Error with "Lease still contains payments";
         end if;
      end loop;
      for Value of IMO.Database.Deposit.Get_List loop
         if Value.Lease_Id = Id then
            raise Data_Error with "Lease still contains deposit movements";
         end if;
      end loop;
      for Value of IMO.Database.Billing.Get_List loop
         if Value.Lease_Id = Id then
            raise Data_Error with "Lease still contains billing records";
         end if;
      end loop;
      IMO.Database.Lease.Delete (Id);
   end Delete_Lease;

   function Get_Lease_List return Lease_Vectors.Vector is
     (IMO.Database.Lease.Get_List);

   function Get_Lease_List_From_Unit_Id (Unit_Id : Id_Type) return Lease_Vectors.Vector is
      Result : Lease_Vectors.Vector;
   begin
      Units.Require_Unit (Unit_Id);
      for Value of Get_Lease_List loop
         if Value.Unit_Id = Unit_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Lease_List_From_Unit_Id;

   function Get_Lease_List_From_Tenant_Id (Tenant_Id : Id_Type) return Lease_Vectors.Vector is
      Result : Lease_Vectors.Vector;
   begin
      Tenants.Require_Tenant (Tenant_Id);
      for Value of Get_Lease_List loop
         if Value.Tenant_Id = Tenant_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Lease_List_From_Tenant_Id;

   function Get_Rent_Total (Id : Id_Type) return Amount_Type is
      Total : Amount_Type := 0.0;
   begin
      Require_Lease (Id);
      for Value of IMO.Database.Rent.Get_List loop
         if Value.Lease_Id = Id then
            Total := Total + (Value.Base_Rent + Value.Service_Charges);
         end if;
      end loop;
      return Total;
   end Get_Rent_Total;

   function Get_Payment_Total (Id : Id_Type) return Amount_Type is
      Total : Amount_Type := 0.0;
   begin
      Require_Lease (Id);
      for Value of IMO.Database.Payment.Get_List loop
         if Value.Lease_Id = Id then
            Total := Total + Value.Amount;
         end if;
      end loop;
      return Total;
   end Get_Payment_Total;

   function Get_Balance (Id : Id_Type) return Amount_Type is
     (Get_Rent_Total (Id) - Get_Payment_Total (Id));

   function Get_Deposit_Balance (Id : Id_Type) return Amount_Type is
      Total : Amount_Type := 0.0;
   begin
      Require_Lease (Id);
      for Value of IMO.Database.Deposit.Get_List loop
         if Value.Lease_Id = Id then
            Total := Total + Value.Amount;
         end if;
      end loop;
      return Total;
   end Get_Deposit_Balance;
end IMO.Core.Leases;
