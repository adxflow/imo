with IMO.Database.Deposit;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Leases;

package body IMO.Core.Deposits is

   -- Check the resulting credit excluding the prior version of a movement.
   function Remaining (Lease_Id, Excluded : Id_Type) return Amount_Type is
      Total : Amount_Type := 0.0;
   begin
      for Value of Get_Deposit_List loop
         if Value.Lease_Id = Lease_Id and then Value.Id /= Excluded then
            Total := Total + Value.Amount;
         end if;
      end loop;
      return Total;
   end Remaining;

   procedure Save_Deposit (Item : in out Deposit_Record_Type) is
   begin
      Leases.Require_Lease (Item.Lease_Id);
      if Item.Id /= No_Id and then Get_Deposit (Item.Id).Lease_Id /= Item.Lease_Id then
         raise Data_Error with "Deposit cannot be moved to another Lease";
      end if;
      Leases.Require_Date (Item.Date);
      if Item.Amount = 0.0 then
         raise Data_Error with "Deposit movement must not be zero";
      end if;
      if Remaining (Item.Lease_Id, Item.Id) + Item.Amount < 0.0 then
         raise Data_Error with "Deposit refund exceeds recorded deposits";
      end if;
      IMO.Database.Deposit.Save (Item);
   end Save_Deposit;

   function Get_Deposit (Id : Id_Type) return Deposit_Record_Type is
     (IMO.Database.Deposit.Get (Id));

   procedure Require_Deposit (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Deposit must be saved first";
      end if;
      if Get_Deposit (Id).Id /= Id then
         raise Data_Error with "Invalid Deposit identity";
      end if;
   end Require_Deposit;

   procedure Delete_Deposit (Id : Id_Type) is
   begin
      Require_Deposit (Id);
      if Remaining (Get_Deposit (Id).Lease_Id, Id) < 0.0 then
         raise Data_Error with "Deletion would leave a negative deposit balance";
      end if;
      IMO.Database.Deposit.Delete (Id);
   end Delete_Deposit;

   function Get_Deposit_List return Deposit_Vectors.Vector is
     (IMO.Database.Deposit.Get_List);

   function Get_Deposit_List_From_Lease_Id (Lease_Id : Id_Type) return Deposit_Vectors.Vector is
      Result : Deposit_Vectors.Vector;
   begin
      Leases.Require_Lease (Lease_Id);
      for Value of Get_Deposit_List loop
         if Value.Lease_Id = Lease_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Deposit_List_From_Lease_Id;

end IMO.Core.Deposits;
