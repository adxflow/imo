with IMO.Model.Billing; use IMO.Model.Billing;

package IMO.Database.Billing is
   procedure Save (Item : in out Billing_Record_Type);
   function Get (Id : Id_Type) return Billing_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Billing_Vectors.Vector;
end IMO.Database.Billing;
