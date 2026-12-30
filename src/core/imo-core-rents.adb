with IMO.Database.Rent;
with IMO.Core.Leases;

package body IMO.Core.Rents is

   procedure Save_Rent (Item : in out Rent_Record_Type) is
   begin
      Leases.Require_Lease (Item.Lease_Id);
      if Item.Id /= No_Id and then Get_Rent (Item.Id).Lease_Id /= Item.Lease_Id then
         raise Data_Error with "Rent cannot be moved to another Lease";
      end if;
      Leases.Require_Date (Item.Month);
      if Leases.Month_Start (Item.Month) /= Item.Month then
         raise Data_Error with "Rent month must be the first day of a month";
      end if;
      if not Leases.Covers_Month (Leases.Get_Lease (Item.Lease_Id), Item.Month) then
         raise Data_Error with "Rent month is outside the lease";
      end if;
      if Item.Base_Rent < 0.0 or else Item.Service_Charges < 0.0 then
         raise Data_Error with "Rent amounts must be nonnegative";
      end if;
      if Item.Base_Rent > Amount_Type'Last - Item.Service_Charges then
         raise Data_Error with "Rent total exceeds amount range";
      end if;
      if Item.Id /= No_Id and then Get_Rent (Item.Id).Month /= Item.Month then
         raise Data_Error with "Rent month cannot be changed";
      end if;
      for Other of Get_Rent_List loop
         if Other.Id /= Item.Id and then Other.Lease_Id = Item.Lease_Id
           and then Other.Month = Item.Month
         then
            raise Data_Error with "Rent already exists for this month";
         end if;
      end loop;
      IMO.Database.Rent.Save (Item);
   end Save_Rent;

   function Get_Rent (Id : Id_Type) return Rent_Record_Type is
     (IMO.Database.Rent.Get (Id));

   procedure Require_Rent (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Rent must be saved first";
      end if;
      if Get_Rent (Id).Id /= Id then
         raise Data_Error with "Invalid Rent identity";
      end if;
   end Require_Rent;

   procedure Delete_Rent (Id : Id_Type) is
   begin
      Require_Rent (Id);
      IMO.Database.Rent.Delete (Id);
   end Delete_Rent;

   function Get_Rent_List return Rent_Vectors.Vector is
     (IMO.Database.Rent.Get_List);

   function Get_Rent_List_From_Lease_Id (Lease_Id : Id_Type) return Rent_Vectors.Vector is
      Result : Rent_Vectors.Vector;
   begin
      Leases.Require_Lease (Lease_Id);
      for Value of Get_Rent_List loop
         if Value.Lease_Id = Lease_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Rent_List_From_Lease_Id;

   function Get_Total (Item : Rent_Record_Type) return Amount_Type is
     (Item.Base_Rent + Item.Service_Charges);
end IMO.Core.Rents;
