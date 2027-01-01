with IMO.Core.Bank_Import;

package body IMO.Bank_Import is
   procedure Import_CSV (Filename : String; Result : out Import_Result_Type) is
   begin
      Core.Bank_Import.Import_CSV
        (Filename, Result.Booked, Result.Inserted, Result.Duplicates, Result.Pending);
   end Import_CSV;
end IMO.Bank_Import;
