with IMO.Database.Billing;
with IMO.Core.Leases;

package body IMO.Core.Billing is

   procedure Save_Billing (Item : in out Billing_Record_Type) is
   begin
      Leases.Require_Lease (Item.Lease_Id);
      if Item.Id /= No_Id and then Get_Billing (Item.Id).Lease_Id /= Item.Lease_Id then
         raise Data_Error with "Billing cannot be moved to another Lease";
      end if;
      Leases.Require_Date (Item.Start_Date);
      Leases.Require_Date (Item.End_Date);
      if Item.End_Date < Item.Start_Date then
         raise Data_Error with "Billing end date precedes start date";
      end if;
      if not Leases.Covers_Period (Leases.Get_Lease (Item.Lease_Id),
                                  Item.Start_Date, Item.End_Date)
      then
         raise Data_Error with "Billing period is outside the lease";
      end if;
      if Item.Costs < 0.0 or else Item.Prepayments < 0.0 then
         raise Data_Error with "Billing amounts must be nonnegative";
      end if;
      for Other of Get_Billing_List loop
         if Other.Id /= Item.Id and then Other.Lease_Id = Item.Lease_Id
           and then Item.Start_Date <= Other.End_Date
           and then Other.Start_Date <= Item.End_Date
         then
            raise Data_Error with "Billing periods overlap";
         end if;
      end loop;
      IMO.Database.Billing.Save (Item);
   end Save_Billing;

   function Get_Billing (Id : Id_Type) return Billing_Record_Type is
     (IMO.Database.Billing.Get (Id));

   procedure Require_Billing (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Billing must be saved first";
      end if;
      if Get_Billing (Id).Id /= Id then
         raise Data_Error with "Invalid Billing identity";
      end if;
   end Require_Billing;

   procedure Delete_Billing (Id : Id_Type) is
   begin
      Require_Billing (Id);
      IMO.Database.Billing.Delete (Id);
   end Delete_Billing;

   function Get_Billing_List return Billing_Vectors.Vector is
     (IMO.Database.Billing.Get_List);

   function Get_Billing_List_From_Lease_Id (Lease_Id : Id_Type) return Billing_Vectors.Vector is
      Result : Billing_Vectors.Vector;
   begin
      Leases.Require_Lease (Lease_Id);
      for Value of Get_Billing_List loop
         if Value.Lease_Id = Lease_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Billing_List_From_Lease_Id;

   function Get_Balance (Item : Billing_Record_Type) return Amount_Type is
     (Item.Costs - Item.Prepayments);
end IMO.Core.Billing;
