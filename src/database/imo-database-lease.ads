with IMO.Model.Leases; use IMO.Model.Leases;

package IMO.Database.Lease is
   procedure Save (Item : in out Lease_Record_Type);
   function Get (Id : Id_Type) return Lease_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Lease_Vectors.Vector;
end IMO.Database.Lease;
