with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Command_Line;
with Ada.Directories;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Application.SQLite;
with IMO.Bank_Accounts; use IMO.Bank_Accounts;
with IMO.Bank_Transactions; use IMO.Bank_Transactions;
with IMO.Bank_Import; use IMO.Bank_Import;
with IMO.Types; use IMO.Types;

procedure Test_Bank_Import is
   Account, Other, Duplicate : Bank_Account_Type;
   Accounts : Bank_Account_List_Type;
   Transactions : Bank_Transaction_List_Type;
   Result : Import_Result_Type;
   File : constant String := "tests/fixtures/bank_camt_v8.csv";
   Invalid_File : constant String := "tests/fixtures/bank_camt_v8_invalid.csv";
   Persistent : constant Boolean := Ada.Command_Line.Argument_Count = 1;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Verify_Imported is
   begin
      Transactions.Load;
      Check (Transactions.Count = 4, "four booked rows preserved, including two identical occurrences");
      Check (Transactions.Element (1).Amount = 850.50 and then Transactions.Element (2).Amount = 850.50,
             "duplicate source occurrences preserved");
      Check (Transactions.Element (3).Amount = -1234.56 and then Transactions.Element (4).Amount = 0.0,
             "exact signed values including zero");
      Check (To_String (Transactions.Element (1).Counterparty_Name) = "Müller", "UTF-8 name");
      Check (To_String (Transactions.Element (1).Purpose) = "Miete; ""Januar""" & ASCII.LF & "Überweisung",
             "quoted separator, escaped quote, multiline purpose");
      Check (Transactions.Element (1).Booking_Date = Time_Type
        (Ada.Calendar.Formatting.Value ("2026-01-02 00:00:00", Time_Zone => 0)),
        "booking date");
   end Verify_Imported;
begin
   if Persistent then
      if Ada.Directories.Exists (Ada.Command_Line.Argument (1)) then raise Program_Error with "fresh DB required"; end if;
      IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
   else
      IMO.Application.Initialize;
   end if;
   Account.Create;
   Account.Set_Name ("Testkonto");
   Account.Set_IBAN ("de89 3704 0044 0532 0130 00");
   Account.Save;
   Check (Account.Get_IBAN = "DE89370400440532013000", "canonical IBAN");

   Duplicate.Create;
   Duplicate.Set_Name ("Duplicate");
   Duplicate.Set_IBAN (Account.Get_IBAN);
   begin
      Duplicate.Save;
      raise Program_Error with "duplicate IBAN accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Other.Create;
   Other.Set_Name ("Other bank");
   Other.Set_IBAN ("DE12500105170648489890");
   Other.Save;

   Import_CSV (File, Result);
   Check (Result.Booked = 4 and Result.Inserted = 4 and Result.Duplicates = 0 and Result.Pending = 1, "first import");
   Verify_Imported;
   Import_CSV (File, Result);
   Check (Result.Inserted = 0 and Result.Duplicates = 4 and Result.Pending = 1, "idempotent import");
   Verify_Imported;
   Transactions.Load (Account);
   Check (Transactions.Count = 4, "typed account filter");
   Transactions.Load (Other);
   Check (Transactions.Is_Empty, "no cross-account records");

   begin
      Import_CSV (Invalid_File, Result);
      raise Program_Error with "invalid amount accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Verify_Imported;
   begin
      Account.Delete;
      raise Program_Error with "account with transactions deleted";
   exception
      when IMO.Data_Error => null;
   end;
   Account.Set_Currency ("USD");
   begin
      Account.Save;
      raise Program_Error with "account currency changed despite historical transactions";
   exception
      when IMO.Data_Error => null;
   end;
   Other.Delete;
   Accounts.Load;
   Check (Accounts.Count = 1 and then To_String (Accounts.First_Element.Currency) = "EUR", "failed update rolled back");
   if Persistent then
      IMO.Application.Shutdown;
      IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
      Verify_Imported;
      Import_CSV (File, Result);
      Check (Result.Inserted = 0 and Result.Duplicates = 4, "dedup after persistent reopen");
   end if;

   -- Delete the complete snapshot across two bank accounts. A failed second
   -- row must restore the first row; neither the accounts nor the sequence
   -- is removed. Reimport of the original file is possible afterwards.
   declare
      Second_Account : Bank_Account_Type;
      Extra : Bank_Transaction_Type;
      Selected : Bank_Transaction_List_Type;
      Changed : Bank_Transaction_Record_Type;
      Last_Id : Id_Type;
   begin
      Second_Account.Create;
      Second_Account.Set_Name ("Second deletion account");
      Second_Account.Set_IBAN ("DE12500105170648489890");
      Second_Account.Save;
      Extra.Create (Second_Account);
      Extra.Set_Booking_Date (Transactions.First_Element.Booking_Date);
      Extra.Set_Value_Date (Transactions.First_Element.Value_Date);
      Extra.Set_Amount (-10.0);
      Extra.Save;
      Transactions.Load;
      Check (Transactions.Count = 5, "second account transaction");
      Last_Id := Transactions.Last_Element.Id;
      Selected.Append (Transactions.First_Element);
      Changed := Transactions.Last_Element;
      Changed.Purpose := To_Unbounded_String ("Stale deletion snapshot");
      Selected.Append (Changed);
      begin
         Delete_Bank_Transactions (Selected);
         raise Program_Error with "changed bank snapshot accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Transactions.Load;
      Check (Transactions.Count = 5, "rollback restores all bank transactions");
      Delete_Bank_Transactions (Transactions);
      Check (Transactions.Count = 5, "detached snapshot remains unchanged");
      if Persistent then
         IMO.Application.Shutdown;
         IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
      end if;
      Transactions.Load;
      Accounts.Load;
      Check (Transactions.Is_Empty and Accounts.Count = 2, "all transactions deleted, accounts retained");
      Delete_Bank_Transactions (Transactions);
      Import_CSV (File, Result);
      Check (Result.Inserted = 4 and Result.Duplicates = 0, "bank statement can be reimported");
      Verify_Imported;
      Check (Transactions.First_Element.Id > Last_Id, "bank transaction IDs are never reused");
   end;
   IMO.Application.Shutdown;
   Put_Line ("PASS: bank accounts, CSV parsing, exact amounts, filtering, repeat import, pending, rollback, protected account, atomic all-account deletion and reimport");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Bank_Import;
