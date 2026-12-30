with IMO.Database.Payment;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Leases;

package body IMO.Core.Payments is

   procedure Save_Payment (Item : in out Payment_Record_Type) is
   begin
      Leases.Require_Lease (Item.Lease_Id);
      if Item.Id /= No_Id and then Get_Payment (Item.Id).Lease_Id /= Item.Lease_Id then
         raise Data_Error with "Payment cannot be moved to another Lease";
      end if;
      Leases.Require_Date (Item.Date);
      if Item.Amount <= 0.0 then
         raise Data_Error with "Payment amount must be positive";
      end if;
      IMO.Database.Payment.Save (Item);
   end Save_Payment;

   function Get_Payment (Id : Id_Type) return Payment_Record_Type is
     (IMO.Database.Payment.Get (Id));

   procedure Require_Payment (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Payment must be saved first";
      end if;
      if Get_Payment (Id).Id /= Id then
         raise Data_Error with "Invalid Payment identity";
      end if;
   end Require_Payment;

   procedure Delete_Payment (Id : Id_Type) is
   begin
      Require_Payment (Id);
      IMO.Database.Payment.Delete (Id);
   end Delete_Payment;

   function Get_Payment_List return Payment_Vectors.Vector is
     (IMO.Database.Payment.Get_List);

   function Get_Payment_List_From_Lease_Id (Lease_Id : Id_Type) return Payment_Vectors.Vector is
      Result : Payment_Vectors.Vector;
   begin
      Leases.Require_Lease (Lease_Id);
      for Value of Get_Payment_List loop
         if Value.Lease_Id = Lease_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Payment_List_From_Lease_Id;

end IMO.Core.Payments;
