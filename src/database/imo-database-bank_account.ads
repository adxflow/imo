with IMO.Model.Bank_Accounts; use IMO.Model.Bank_Accounts;

package IMO.Database.Bank_Account is
   procedure Save (Item : in out Bank_Account_Record_Type);
   function Get (Id : Id_Type) return Bank_Account_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Bank_Account_Vectors.Vector;
end IMO.Database.Bank_Account;
