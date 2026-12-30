with IMO.Model.Tenants; use IMO.Model.Tenants;

package IMO.Database.Tenant is
   procedure Save (Item : in out Tenant_Record_Type);
   function Get (Id : Id_Type) return Tenant_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Tenant_Vectors.Vector;
end IMO.Database.Tenant;
