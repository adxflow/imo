with IMO.Model.Deposits; use IMO.Model.Deposits;

package IMO.Core.Deposits is
   procedure Save_Deposit (Item : in out Deposit_Record_Type);
   function Get_Deposit (Id : Id_Type) return Deposit_Record_Type;
   procedure Delete_Deposit (Id : Id_Type);
   function Get_Deposit_List return Deposit_Vectors.Vector;
   function Get_Deposit_List_From_Lease_Id (Lease_Id : Id_Type) return Deposit_Vectors.Vector;
   procedure Require_Deposit (Id : Id_Type);
end IMO.Core.Deposits;
