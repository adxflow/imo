package IMO.Core.Bank_Import is
   procedure Import_CSV (Filename : String; Booked, Inserted, Duplicates, Pending : out Natural);
end IMO.Core.Bank_Import;
