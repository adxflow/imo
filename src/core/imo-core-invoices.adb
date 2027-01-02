with IMO.Database.Invoice;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Buildings;
with IMO.Core.Bank_Transactions;
with IMO.Model.Bank_Transactions;
with IMO.Database.Payment;

package body IMO.Core.Invoices is

   function Source (Transaction_Id, Invoice_Id : Id_Type)
     return Model.Bank_Transactions.Bank_Transaction_Record_Type is
   begin
      if Transaction_Id = No_Id then
         raise Data_Error with "Kontoumsatz muss zuerst gespeichert werden";
      end if;
      declare
         Tx : constant Model.Bank_Transactions.Bank_Transaction_Record_Type :=
           Bank_Transactions.Get_Bank_Transaction (Transaction_Id);
      begin
         if not Tx.Booked or else Tx.Amount >= 0.0 or else To_String (Tx.Currency) /= "EUR" then
            raise Data_Error with "Nur gebuchte EUR-Ausgaben können einer Rechnung zugeordnet werden";
         end if;
         for Invoice of Get_Invoice_List loop
            if Invoice.Bank_Transaction_Id = Transaction_Id and then Invoice.Id /= Invoice_Id then
               raise Data_Error with "Kontoumsatz ist bereits einer Rechnung zugeordnet";
            end if;
         end loop;
         for Payment of IMO.Database.Payment.Get_List loop
            if Payment.Bank_Transaction_Id = Transaction_Id then
               raise Data_Error with "Kontoumsatz ist bereits einer Zahlung zugeordnet";
            end if;
         end loop;
         return Tx;
      end;
   end Source;

   function New_From_Bank_Transaction (Building_Id, Transaction_Id : Id_Type)
     return Invoice_Record_Type is
   begin
      Buildings.Require_Building (Building_Id);
      declare
         Tx : constant Model.Bank_Transactions.Bank_Transaction_Record_Type := Source (Transaction_Id, No_Id);
      begin
         return (Building_Id => Building_Id, Bank_Transaction_Id => Transaction_Id,
                 Supplier => Tx.Counterparty_Name, Date => Tx.Booking_Date,
                 Amount => -Tx.Amount, Info => Tx.Purpose, others => <>);
      end;
   end New_From_Bank_Transaction;

   procedure Save_Invoice (Item : in out Invoice_Record_Type) is
   begin
      Buildings.Require_Building (Item.Building_Id);
      if Ada.Strings.Fixed.Trim (To_String (Item.Number), Ada.Strings.Both) = "" then
         raise Data_Error with "Invoice number is required";
      end if;
      if Ada.Strings.Fixed.Trim (To_String (Item.Supplier), Ada.Strings.Both) = "" then
         raise Data_Error with "Invoice supplier is required";
      end if;
      if Item.Date = No_Time then
         raise Data_Error with "Invoice date is required";
      end if;
      if Item.Due_Date /= No_Time and then Item.Due_Date < Item.Date then
         raise Data_Error with "Invoice due date cannot precede invoice date";
      end if;
      if Item.Amount <= 0.0 then
         raise Data_Error with "Invoice amount must be positive";
      end if;
      if Item.Id /= No_Id then
         declare
            Previous : constant Invoice_Record_Type := Get_Invoice (Item.Id);
         begin
            if Previous.Building_Id /= Item.Building_Id then
               raise Data_Error with "Invoice cannot be moved to another Building";
            end if;
            if Previous.Bank_Transaction_Id /= Item.Bank_Transaction_Id then
               raise Data_Error with "Invoice source has changed; reopen the invoice";
            end if;
         end;
      end if;
      if Item.Bank_Transaction_Id /= No_Id then
         declare
            Tx : constant Model.Bank_Transactions.Bank_Transaction_Record_Type :=
              Source (Item.Bank_Transaction_Id, Item.Id);
            pragma Unreferenced (Tx);
         begin
            null;
         end;
      end if;
      IMO.Database.Invoice.Save (Item);
   end Save_Invoice;

   function Get_Invoice (Id : Id_Type) return Invoice_Record_Type is
     (IMO.Database.Invoice.Get (Id));

   procedure Require_Invoice (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Invoice must be saved first";
      end if;
      if Get_Invoice (Id).Id /= Id then
         raise Data_Error with "Invalid Invoice identity";
      end if;
   end Require_Invoice;

   procedure Delete_Invoice (Id : Id_Type) is
   begin
      Require_Invoice (Id);
      IMO.Database.Invoice.Delete (Id);
   end Delete_Invoice;

   function Get_Invoice_List return Invoice_Vectors.Vector is
     (IMO.Database.Invoice.Get_List);

   function Get_Invoice_List_From_Building_Id
     (Building_Id : Id_Type) return Invoice_Vectors.Vector
   is
      Result : Invoice_Vectors.Vector;
   begin
      Buildings.Require_Building (Building_Id);
      for Invoice of Get_Invoice_List loop
         if Invoice.Building_Id = Building_Id then
            Result.Append (Invoice);
         end if;
      end loop;
      return Result;
   end Get_Invoice_List_From_Building_Id;
end IMO.Core.Invoices;
