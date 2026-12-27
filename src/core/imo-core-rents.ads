with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Rents; use IMO.Model.Rents;

package IMO.Core.Rents is
   procedure Save_Rent (Item : in out Rent_Record_Type);
   function Get_Rent (Id : Id_Type) return Rent_Record_Type;
   procedure Delete_Rent (Id : Id_Type);
   function Get_Rent_List return Rent_Vectors.Vector;
   function Get_Rent_List_From_Lease_Id (Lease_Id : Id_Type) return Rent_Vectors.Vector;
   function Get_Total (Item : Rent_Record_Type) return Amount_Type;
   procedure Require_Rent (Id : Id_Type);
end IMO.Core.Rents;
