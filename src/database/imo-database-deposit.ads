with IMO.Model.Deposits; use IMO.Model.Deposits;

package IMO.Database.Deposit is
   procedure Save (Item : in out Deposit_Record_Type);
   function Get (Id : Id_Type) return Deposit_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Deposit_Vectors.Vector;
end IMO.Database.Deposit;
