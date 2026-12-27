with IMO.Model.Tenants; use IMO.Model.Tenants;

package IMO.Core.Tenants is
   procedure Save_Tenant (Item : in out Tenant_Record_Type);
   function Get_Tenant (Id : Id_Type) return Tenant_Record_Type;
   procedure Delete_Tenant (Id : Id_Type);
   function Get_Tenant_List return Tenant_Vectors.Vector;
   procedure Require_Tenant (Id : Id_Type);
end IMO.Core.Tenants;
