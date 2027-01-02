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
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Tenants; use IMO.Tenants;
with IMO.Leases; use IMO.Leases;
with IMO.Payments; use IMO.Payments;
with IMO.Types; use IMO.Types;

procedure Test_Payment_Assignment is
   Account : Bank_Account_Type;
   Property : Property_Type;
   Building : Building_Type;
   First_Unit, Second_Unit : Unit_Type;
   First_Tenant, Second_Tenant : Tenant_Type;
   First_Lease, Old_Lease, Other_Lease : Lease_Type;
   Manual : Payment_Type;
   Payments : Payment_List_Type;
   Transactions : Bank_Transaction_List_Type;
   Imported : Import_Result_Type;
   Result : Assignment_Result_Type;
   Persistent : constant Boolean := Ada.Command_Line.Argument_Count = 1;
   Payer : constant String := "DE12500105170648489890";
   Unknown : constant String := "DE89370400440532013000";

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   function Day (Value : String) return Time_Type is
     (Time_Type (Ada.Calendar.Formatting.Value (Value & " 00:00:00", Time_Zone => 0)));

   procedure Add_Transaction (Date : Time_Type; Amount : Amount_Type; IBAN : String := Payer;
                              Booked : Boolean := True) is
      Tx : Bank_Transaction_Type;
   begin
      Tx.Create (Account);
      Tx.Set_Booking_Date (Date);
      Tx.Set_Value_Date (Date);
      Tx.Set_Amount (Amount);
      Tx.Set_Counterparty_IBAN (IBAN);
      Tx.Set_Purpose ("Synthetic payment");
      Tx.Set_Booked (Booked);
      Tx.Save;
   end Add_Transaction;

   procedure Verify_Payments is
      Linked, Manual_Count : Natural := 0;
      None_Seen : Boolean := False;
      Last_Source : Id_Type := No_Id;
   begin
      Payments.Load;
      Transactions.Load;
      Check (Payments.Count = 4, "three assigned, one manual");
      for Payment of Payments loop
         if Payment.Bank_Transaction_Id = No_Id then
            Manual_Count := Manual_Count + 1;
            None_Seen := Payment.Amount = 50.0;
         else
            Linked := Linked + 1;
            Check (Payment.Bank_Transaction_Id /= Last_Source, "unique source IDs");
            Last_Source := Payment.Bank_Transaction_Id;
            declare
               Tx : Bank_Transaction_Type;
            begin
               Tx.Open (Payment.Bank_Transaction_Id);
               Check (Tx.Get_Amount = Payment.Amount and then Tx.Get_Booking_Date = Payment.Date,
                      "amount and date preserved");
               Check (Tx.Get_Booked and then Payment.Amount > 0.0, "eligible transaction");
            end;
         end if;
      end loop;
      Check (Linked = 3 and then Manual_Count = 1 and then None_Seen, "manual source absent and all new linked");
   end Verify_Payments;

begin
   if Persistent then
      if Ada.Directories.Exists (Ada.Command_Line.Argument (1)) then raise Program_Error with "fresh DB required"; end if;
      IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
   else
      IMO.Application.Initialize;
   end if;

   Account.Create; Account.Set_Name ("Synthetic account"); Account.Set_IBAN (Unknown); Account.Save;
   Property.Create; Property.Set_Name ("Test property"); Property.Save;
   Building.Create (Property); Building.Set_Name ("Test building"); Building.Save;
   First_Unit.Create (Building); First_Unit.Set_Name ("First"); First_Unit.Set_Area (70.0); First_Unit.Save;
   Second_Unit.Create (Building); Second_Unit.Set_Name ("Second"); Second_Unit.Set_Area (70.0); Second_Unit.Save;
   First_Tenant.Create; First_Tenant.Set_Last_Name ("First tenant");
   First_Tenant.Set_IBAN ("de12 5001 0517 0648 4898 90"); First_Tenant.Save;
   Second_Tenant.Create; Second_Tenant.Set_Last_Name ("Second tenant"); Second_Tenant.Set_IBAN (Payer);
   Second_Tenant.Save;
   First_Lease.Create (First_Unit, First_Tenant);
   First_Lease.Set_Start_Date (Day ("2026-01-01")); First_Lease.Set_End_Date (Day ("2026-06-30"));
   First_Lease.Set_Base_Rent (850.0); First_Lease.Save;
   Old_Lease.Create (Second_Unit, Second_Tenant);
   Old_Lease.Set_Start_Date (Day ("2025-01-01")); Old_Lease.Set_End_Date (Day ("2025-12-31")); Old_Lease.Save;
   Other_Lease.Create (Second_Unit, Second_Tenant);
   Other_Lease.Set_Start_Date (Day ("2026-02-01")); Other_Lease.Set_End_Date (Day ("2026-06-30")); Other_Lease.Save;

   Import_CSV ("tests/fixtures/bank_camt_v8.csv", Imported);
   Check (Imported.Inserted = 4, "synthetic bank statement imported");
   Manual.Create (First_Lease); Manual.Set_Date (Day ("2026-01-01"));
   Manual.Set_Amount (50.0); Manual.Save;
   Check (Manual.Get_Bank_Transaction_Id = No_Id, "manual payment has no source");
   Add_Transaction (Day ("2026-01-16"), 50.0); -- potential manual duplicate in same month
   Add_Transaction (Day ("2026-01-17"), 300.00); -- partial payment
   Add_Transaction (Day ("2026-01-18"), 900.00, Unknown);
   Add_Transaction (Day ("2026-01-19"), 100.00, Booked => False);
   Add_Transaction (Day ("2026-02-10"), 200.00); -- two active leases
   Add_Transaction (Day ("2026-07-01"), 100.00); -- no active lease

   -- The new user-confirmed single-payment path shares the same eligibility
   -- and matching rules. Drafts are not persisted until Save.
   Transactions.Load;
   for Record_Item of Transactions loop
      if Record_Item.Amount = 850.50 and then Record_Item.Booked then
         declare
            Tx : Bank_Transaction_Type;
            Draft, Duplicate : Payment_Type;
         begin
            Tx.Open (Record_Item.Id);
            Check (Suggested_Lease_Id (Tx) = First_Lease.Get_Id, "unique lease suggestion");
            Draft.Create (First_Lease, Tx);
            Duplicate.Create (First_Lease, Tx);
            Check (Draft.Get_Id = No_Id and then Draft.Get_Bank_Transaction_Id = Tx.Get_Id
                   and then Draft.Get_Date = Tx.Get_Booking_Date
                   and then Draft.Get_Amount = Tx.Get_Amount, "linked unsaved draft populated");
            Payments.Load;
            Check (Payments.Count = 1, "two drafts did not insert payments");
            Draft.Save;
            begin
               Duplicate.Save;
               raise Program_Error with "duplicate draft persisted";
            exception
               when IMO.Data_Error => null;
            end;
            Draft.Delete;
            Duplicate.Save;
            Duplicate.Delete;
         end;
         exit;
      end if;
   end loop;
   for Record_Item of Transactions loop
      if Record_Item.Amount in 200.00 | 900.00 then
         declare
            Tx : Bank_Transaction_Type;
         begin
            Tx.Open (Record_Item.Id);
            Check (Suggested_Lease_Id (Tx) = No_Id, "ambiguous or unknown source needs manual lease");
         end;
      elsif Record_Item.Amount < 0.0 then
         declare
            Tx : Bank_Transaction_Type;
            Draft : Payment_Type;
         begin
            Tx.Open (Record_Item.Id);
            begin
               Draft.Create (First_Lease, Tx);
               raise Program_Error with "expense accepted as payment";
            exception
               when IMO.Data_Error => null;
            end;
         end;
      end if;
   end loop;

   Assign_Bank_Transactions (Result);
   Check (Result.Created = 3 and then Result.Already_Linked = 0 and then Result.Manual_Match = 1
          and then Result.Unmatched = 2 and then Result.Ambiguous = 1 and then Result.Ineligible = 3,
          "first assignment counts");
   Verify_Payments;
   Assign_Bank_Transactions (Result);
   Check (Result.Created = 0 and then Result.Already_Linked = 3, "idempotent assignment");
   Verify_Payments;

   -- Correct an imported payment without losing its provenance, then delete
   -- and explicitly run the assignment again.
   declare
      Item : Payment_Type;
      Source : Bank_Transaction_Type;
      Source_Id : constant Id_Type := Payments.Element (2).Bank_Transaction_Id;
   begin
      Check (Source_Id /= No_Id, "source identity assigned");
      Item.Open (Payments.Element (2).Id);
      Item.Set_Info ("Manual correction");
      Item.Save;
      Check (Item.Get_Bank_Transaction_Id = Source_Id, "edit preserves source");
      Source.Open (Source_Id);
      begin
         Source.Delete;
         raise Program_Error with "referenced bank transaction deleted";
      exception
         when IMO.Data_Error => null;
      end;
      Item.Delete;
      Check (Source.Get_Id = Source_Id, "payment delete leaves transaction");
      Assign_Bank_Transactions (Result);
      Check (Result.Created = 1 and then Result.Already_Linked = 2, "explicit reassignment after delete");
   end;
   Verify_Payments;

   -- Bulk deletion uses the exact selected snapshot. A failure on the
   -- second record must restore the first one, including its source link.
   declare
      Selected : Payment_List_Type;
      Changed : Payment_Record_Type := Payments.Element (3);
      Bank_Count : constant Natural := Transactions.Count;
   begin
      Selected.Append (Payments.Element (2));
      Changed.Info := To_Unbounded_String ("Stale snapshot");
      Selected.Append (Changed);
      begin
         Delete_Payments (Selected);
         raise Program_Error with "changed snapshot accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Verify_Payments;
      Selected.Replace_Element (2, Selected.Element (1));
      begin
         Delete_Payments (Selected);
         raise Program_Error with "duplicate snapshot accepted";
      exception
         when IMO.Not_Found => null;
      end;
      Verify_Payments;
      Selected.Replace_Element (2, Payments.Element (3));
      Delete_Payments (Selected);
      Check (Selected.Count = 2, "snapshot unchanged");
      Payments.Load;
      Transactions.Load;
      Check (Payments.Count = 2 and then Payments.Element (1).Id = Manual.Get_Id,
             "unselected manual and linked payments preserved");
      Check (Transactions.Count = Bank_Count, "bank statement unchanged");
      Assign_Bank_Transactions (Result);
      Check (Result.Created = 2 and then Result.Already_Linked = 1,
             "deleted bank payments can be reassigned");
      Verify_Payments;
   end;
   if Persistent then
      IMO.Application.Shutdown;
      IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
      Verify_Payments;
      Assign_Bank_Transactions (Result);
      Check (Result.Created = 0 and then Result.Already_Linked = 3, "idempotent after reopen");
   end if;
   -- Bulk source deletion is different from single-object Delete: detach
   -- the linked payments, but keep every financial record and its other data.
   declare
      Original : constant Payment_List_Type := Payments;
      Sources : Bank_Transaction_List_Type;
      Changed : Bank_Transaction_Record_Type;
      First_Source : constant Id_Type := Original.Element (2).Bank_Transaction_Id;
   begin
      Transactions.Load;
      for Tx of Transactions loop
         if Tx.Id = First_Source then Sources.Append (Tx); end if;
      end loop;
      Check (Sources.Count = 1, "linked source selected for rollback test");
      Changed := Transactions.Last_Element;
      Changed.Purpose := To_Unbounded_String ("Stale snapshot");
      Sources.Append (Changed);
      begin
         Delete_Bank_Transactions (Sources);
         raise Program_Error with "stale source deletion accepted";
      exception
         when IMO.Data_Error => null;
      end;
      Verify_Payments;
      Check (Payments.Element (2) = Original.Element (2), "failed batch restores the removed payment link");
      Delete_Bank_Transactions (Transactions);
      if Persistent then
         IMO.Application.Shutdown;
         IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
      end if;
      Transactions.Load;
      Payments.Load;
      Check (Transactions.Is_Empty and then Payments.Count = Original.Count,
             "all source rows deleted, every payment remains");
      for I in Original.First_Index .. Original.Last_Index loop
         declare
            Expected : Payment_Record_Type := Original.Element (I);
         begin
            Expected.Bank_Transaction_Id := No_Id;
            Check (Payments.Element (I) = Expected, "only the source reference changed");
         end;
      end loop;
      Import_CSV ("tests/fixtures/bank_camt_v8.csv", Imported);
      Check (Imported.Inserted = 4, "source can be reimported after delete");
      Assign_Bank_Transactions (Result);
      Check (Result.Created = 0 and then Result.Manual_Match = 2,
             "detached unchanged payments prevent duplicate creation on reimport");
      Payments.Load;
      Check (Payments.Count = Original.Count, "unchanged financial record count after reimport");
   end;
   declare
      Bank_Count : Natural;
   begin
      Transactions.Load;
      Bank_Count := Transactions.Count;
      Delete_Payments (Payments);
      Payments.Load;
      Transactions.Load;
      Check (Payments.Is_Empty and then Transactions.Count = Bank_Count,
             "delete all leaves bank transactions intact");
      Delete_Payments (Payments); -- empty explicit selection is a no-op
   end;
   IMO.Application.Shutdown;
   if Persistent then
      IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
      Payments.Load;
      Check (Payments.Is_Empty, "bulk deletion persists after reopen");
      IMO.Application.Shutdown;
   end if;
   Put_Line ("PASS: bank payment assignment, normalized IBAN, dates, partial payments, manual matches, ambiguity, unique provenance, correction, deletion, repeat, atomic bulk deletion and source unlinking");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Payment_Assignment;
