package IMO.Bank_Import is
   type Import_Result_Type is record
      Booked     : Natural := 0;
      Inserted   : Natural := 0;
      Duplicates : Natural := 0;
      Pending    : Natural := 0;
   end record;

   -- Import a Sparkasse CSV-CAMT V8 file. Accounts must already exist.
   -- Booked rows are imported atomically; pending rows are ignored.
   -- A repeated export matches stored records one occurrence at a time.
   procedure Import_CSV (Filename : String; Result : out Import_Result_Type);
end IMO.Bank_Import;
