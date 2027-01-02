with IMO.Model.Bank_Transactions; use IMO.Model.Bank_Transactions;

package IMO.Database.Bank_Transaction is
   procedure Save (Item : in out Bank_Transaction_Record_Type);
   function Get (Id : Id_Type) return Bank_Transaction_Record_Type;
   procedure Delete (Id : Id_Type);
   procedure Delete_Batch (Items : Bank_Transaction_Vectors.Vector);
   procedure Import_Batch (Items : Bank_Transaction_Vectors.Vector; Inserted, Skipped : out Natural);
   function Get_List return Bank_Transaction_Vectors.Vector;
end IMO.Database.Bank_Transaction;
