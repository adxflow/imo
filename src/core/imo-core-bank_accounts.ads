with IMO.Model.Bank_Accounts; use IMO.Model.Bank_Accounts;

package IMO.Core.Bank_Accounts is
   function Normalize_Account (Value : String) return String;
   function Valid_IBAN (Value : String) return Boolean;
   procedure Save_Bank_Account (Item : in out Bank_Account_Record_Type);
   function Get_Bank_Account (Id : Id_Type) return Bank_Account_Record_Type;
   procedure Delete_Bank_Account (Id : Id_Type);
   function Get_Bank_Account_List return Bank_Account_Vectors.Vector;
   procedure Require_Bank_Account (Id : Id_Type);
end IMO.Core.Bank_Accounts;
