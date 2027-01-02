with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Database.Payment;
with IMO.Database.Invoice;
with IMO.Database.Bank_Transaction;
with IMO.Database.Tenant;
with IMO.Model.Leases; use IMO.Model.Leases;
with IMO.Model.Invoices;
with IMO.Model.Tenants; use IMO.Model.Tenants;
with IMO.Model.Bank_Transactions; use IMO.Model.Bank_Transactions;
with IMO.Core.Bank_Accounts;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Leases;

package body IMO.Core.Payments is

   procedure Assign_Bank_Transactions (Result : out Assignment_Result_Type) is
      Stats : Assignment_Result_Type;
      Existing : constant Payment_Vectors.Vector := IMO.Database.Payment.Get_List;
      Invoices : constant Model.Invoices.Invoice_Vectors.Vector := IMO.Database.Invoice.Get_List;
      Transactions : constant Bank_Transaction_Vectors.Vector := IMO.Database.Bank_Transaction.Get_List;
      All_Leases : constant Lease_Vectors.Vector := Leases.Get_Lease_List;
      Tenants : constant Tenant_Vectors.Vector := IMO.Database.Tenant.Get_List;
      New_Payments : Payment_Vectors.Vector;

      function Already_Assigned (Id : Id_Type) return Boolean is
      begin
         for Payment of Existing loop
            if Payment.Bank_Transaction_Id = Id then
               return True;
            end if;
         end loop;
         return False;
      end Already_Assigned;

      function Manual_Payment_Exists (Lease_Id : Id_Type; Tx : Bank_Transaction_Record_Type) return Boolean is
      begin
         for Payment of Existing loop
            if Payment.Bank_Transaction_Id = No_Id and then Payment.Lease_Id = Lease_Id
              and then Payment.Amount = Tx.Amount
              and then (Leases.Month_Start (Payment.Date) = Leases.Month_Start (Tx.Booking_Date)
                        or else Leases.Month_Start (Payment.Date) = Leases.Month_Start (Tx.Value_Date))
            then
               return True;
            end if;
         end loop;
         return False;
      end Manual_Payment_Exists;

      procedure Assign (Tx : Bank_Transaction_Record_Type) is
         IBAN : constant String := Bank_Accounts.Normalize_Account (To_String (Tx.Counterparty_IBAN));
         Lease_Id : Id_Type := No_Id;
         Matched : Natural := 0;
      begin
         if Already_Assigned (Tx.Id) then
            Stats.Already_Linked := Stats.Already_Linked + 1;
            return;
         end if;
         if not Tx.Booked or else Tx.Amount <= 0.0 or else To_String (Tx.Currency) /= "EUR" then
            Stats.Ineligible := Stats.Ineligible + 1;
            return;
         end if;
         for Invoice of Invoices loop
            if Invoice.Bank_Transaction_Id = Tx.Id then
               Stats.Ineligible := Stats.Ineligible + 1;
               return;
            end if;
         end loop;
         if not Bank_Accounts.Valid_IBAN (IBAN) then
            Stats.Unmatched := Stats.Unmatched + 1;
            return;
         end if;
         begin
            Leases.Require_Date (Tx.Booking_Date);
         exception
            when Data_Error =>
               Stats.Ineligible := Stats.Ineligible + 1;
               return;
         end;

         -- The IBAN can belong to more than one tenant/lease. Count every
         -- saved lease active on the booking date; never guess between them.
         for Tenant of Tenants loop
            if Bank_Accounts.Normalize_Account (To_String (Tenant.IBAN)) = IBAN then
               for Lease of All_Leases loop
                  if Lease.Tenant_Id = Tenant.Id and then
                    Leases.Covers_Period (Lease, Tx.Booking_Date, Tx.Booking_Date)
                  then
                     Matched := Matched + 1;
                     Lease_Id := Lease.Id;
                  end if;
               end loop;
            end if;
         end loop;
         if Matched = 0 then
            Stats.Unmatched := Stats.Unmatched + 1;
         elsif Matched > 1 then
            Stats.Ambiguous := Stats.Ambiguous + 1;
         elsif Manual_Payment_Exists (Lease_Id, Tx) then
            -- Be conservative with earlier manual entries (which may have
            -- been dated to the first of the month). Do not overwrite them.
            Stats.Manual_Match := Stats.Manual_Match + 1;
         else
            New_Payments.Append (Payment_Record_Type'
              (Lease_Id => Lease_Id, Date => Tx.Booking_Date, Amount => Tx.Amount,
               Reference => Tx.Purpose, Bank_Transaction_Id => Tx.Id, others => <>));
         end if;
      end Assign;

      Inserted, Skipped : Natural;
   begin
      for Tx of Transactions loop
         Assign (Tx);
      end loop;
      -- Single atomic batch; the nullable unique foreign key also prevents a
      -- second payment for a transaction, including direct database writes.
      IMO.Database.Payment.Insert_Assignments (New_Payments, Inserted, Skipped);
      Stats.Created := Inserted;
      Stats.Already_Linked := Stats.Already_Linked + Skipped;
      Result := Stats;
   end Assign_Bank_Transactions;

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

   procedure Delete_Payments (Items : Payment_Vectors.Vector) is
   begin
      for Item of Items loop
         if Item.Id = No_Id then
            raise Data_Error with "Payment must be saved first";
         end if;
      end loop;
      IMO.Database.Payment.Delete_Batch (Items);
   end Delete_Payments;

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
