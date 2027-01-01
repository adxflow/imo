with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with IMO.Application;
with IMO.Bank_Accounts; use IMO.Bank_Accounts;
with IMO.Bank_Import; use IMO.Bank_Import;

procedure Bank is
   Account : Bank_Account_Type;
   Result : Import_Result_Type;
begin
   if Ada.Command_Line.Argument_Count not in 1 .. 2 then
      Put_Line ("Usage: bank <CSV-CAMT-V8> [account IBAN]");
      return;
   end if;
   IMO.Application.Initialize;
   Account.Create;
   Account.Set_Name ("Example bank account");
   Account.Set_IBAN (if Ada.Command_Line.Argument_Count = 2 then Ada.Command_Line.Argument (2)
                     else "DE89370400440532013000");
   Account.Save;
   Import_CSV (Ada.Command_Line.Argument (1), Result);
   Put_Line ("Imported:" & Natural'Image (Result.Inserted));
   Put_Line ("Pending:" & Natural'Image (Result.Pending));
   Import_CSV (Ada.Command_Line.Argument (1), Result);
   Put_Line ("Reimport: new" & Natural'Image (Result.Inserted) &
             ", duplicates" & Natural'Image (Result.Duplicates));
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Bank;
