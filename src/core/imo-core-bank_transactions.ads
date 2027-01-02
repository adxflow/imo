with IMO.Model.Bank_Transactions; use IMO.Model.Bank_Transactions;

package IMO.Core.Bank_Transactions is
   procedure Validate (Item : in out Bank_Transaction_Record_Type);
   procedure Import_Batch (Items : Bank_Transaction_Vectors.Vector; Inserted, Skipped : out Natural);
   procedure Save_Bank_Transaction (Item : in out Bank_Transaction_Record_Type);
   function Get_Bank_Transaction (Id : Id_Type) return Bank_Transaction_Record_Type;
   procedure Delete_Bank_Transaction (Id : Id_Type);
   procedure Delete_Bank_Transactions (Items : Bank_Transaction_Vectors.Vector);
   function Get_Bank_Transaction_List return Bank_Transaction_Vectors.Vector;
   function Get_Bank_Transaction_List_From_Bank_Account_Id (Bank_Account_Id : Id_Type) return Bank_Transaction_Vectors.Vector;
   procedure Require_Bank_Transaction (Id : Id_Type);
end IMO.Core.Bank_Transactions;
