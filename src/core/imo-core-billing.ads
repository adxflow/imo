with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Billing; use IMO.Model.Billing;

package IMO.Core.Billing is
   procedure Save_Billing (Item : in out Billing_Record_Type);
   function Get_Billing (Id : Id_Type) return Billing_Record_Type;
   procedure Delete_Billing (Id : Id_Type);
   function Get_Billing_List return Billing_Vectors.Vector;
   function Get_Billing_List_From_Lease_Id (Lease_Id : Id_Type) return Billing_Vectors.Vector;
   function Get_Balance (Item : Billing_Record_Type) return Amount_Type;
   procedure Require_Billing (Id : Id_Type);
end IMO.Core.Billing;
