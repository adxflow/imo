with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Bank_Accounts;
with IMO.Database.Bank_Transaction;
with IMO.Core.Bank_Accounts;

package body IMO.Core.Bank_Transactions is

   procedure Validate (Item : in out Bank_Transaction_Record_Type) is
      Account : constant Model.Bank_Accounts.Bank_Account_Record_Type :=
        Bank_Accounts.Get_Bank_Account (Item.Bank_Account_Id);
   begin
      if Item.Booking_Date = No_Time or else Item.Value_Date = No_Time then
         raise Data_Error with "Buchungstag und Wertstellung sind erforderlich";
      end if;
      Item.Currency := To_Unbounded_String (Bank_Accounts.Normalize_Account (To_String (Item.Currency)));
      if Item.Currency /= Account.Currency then
         raise Data_Error with "Währung stimmt nicht mit dem Bankkonto überein";
      end if;
      Item.Counterparty_IBAN := To_Unbounded_String
        (Bank_Accounts.Normalize_Account (To_String (Item.Counterparty_IBAN)));
      Item.Counterparty_BIC := To_Unbounded_String
        (Bank_Accounts.Normalize_Account (To_String (Item.Counterparty_BIC)));
   end Validate;

   procedure Save_Bank_Transaction (Item : in out Bank_Transaction_Record_Type) is
      Saved : Bank_Transaction_Record_Type := Item;
   begin
      Validate (Saved);
      if Saved.Id /= No_Id and then Get_Bank_Transaction (Saved.Id).Bank_Account_Id /= Saved.Bank_Account_Id then
         raise Data_Error with "Kontoumsatz kann nicht auf ein anderes Konto verschoben werden";
      end if;
      IMO.Database.Bank_Transaction.Save (Saved);
      Item := Saved;
   end Save_Bank_Transaction;

   procedure Import_Batch (Items : Bank_Transaction_Vectors.Vector; Inserted, Skipped : out Natural) is
      Validated : Bank_Transaction_Vectors.Vector;
   begin
      for Item of Items loop
         declare
            Value : Bank_Transaction_Record_Type := Item;
         begin
            if Value.Id /= No_Id or else not Value.Booked then
               raise Data_Error with "Nur neue gebuchte Umsätze können importiert werden";
            end if;
            Validate (Value);
            Validated.Append (Value);
         end;
      end loop;
      IMO.Database.Bank_Transaction.Import_Batch (Validated, Inserted, Skipped);
   end Import_Batch;

   function Get_Bank_Transaction (Id : Id_Type) return Bank_Transaction_Record_Type is
     (IMO.Database.Bank_Transaction.Get (Id));

   procedure Require_Bank_Transaction (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Kontoumsatz muss zuerst gespeichert werden";
      end if;
      if Get_Bank_Transaction (Id).Id /= Id then
         raise Data_Error with "Invalid Bank_Transaction identity";
      end if;
   end Require_Bank_Transaction;

   procedure Delete_Bank_Transaction (Id : Id_Type) is
   begin
      Require_Bank_Transaction (Id);
      IMO.Database.Bank_Transaction.Delete (Id);
   end Delete_Bank_Transaction;

   procedure Delete_Bank_Transactions (Items : Bank_Transaction_Vectors.Vector) is
   begin
      for Item of Items loop
         if Item.Id = No_Id then
            raise Data_Error with "Kontoumsatz muss zuerst gespeichert werden";
         end if;
      end loop;
      -- The database removes source references and deletes the unchanged
      -- transaction snapshot together. Single-object Delete remains protected.
      IMO.Database.Bank_Transaction.Delete_Batch (Items);
   end Delete_Bank_Transactions;

   function Get_Bank_Transaction_List return Bank_Transaction_Vectors.Vector is
     (IMO.Database.Bank_Transaction.Get_List);

   function Get_Bank_Transaction_List_From_Bank_Account_Id
     (Bank_Account_Id : Id_Type) return Bank_Transaction_Vectors.Vector is
      Result : Bank_Transaction_Vectors.Vector;
   begin
      Bank_Accounts.Require_Bank_Account (Bank_Account_Id);
      for Value of Get_Bank_Transaction_List loop
         if Value.Bank_Account_Id = Bank_Account_Id then
            Result.Append (Value);
         end if;
      end loop;
      return Result;
   end Get_Bank_Transaction_List_From_Bank_Account_Id;

end IMO.Core.Bank_Transactions;
