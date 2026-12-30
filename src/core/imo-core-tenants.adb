with IMO.Database.Tenant;
with IMO.Database.Lease;
with IMO.Model.Types; use IMO.Model.Types;

package body IMO.Core.Tenants is

   procedure Save_Tenant (Item : in out Tenant_Record_Type) is
   begin
      Validate_Name (Item.Last_Name);
      IMO.Database.Tenant.Save (Item);
   end Save_Tenant;

   function Get_Tenant (Id : Id_Type) return Tenant_Record_Type is
     (IMO.Database.Tenant.Get (Id));

   procedure Require_Tenant (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Tenant must be saved first";
      end if;
      if Get_Tenant (Id).Id /= Id then
         raise Data_Error with "Invalid Tenant identity";
      end if;
   end Require_Tenant;

   procedure Delete_Tenant (Id : Id_Type) is
   begin
      Require_Tenant (Id);
      for Lease of IMO.Database.Lease.Get_List loop
         if Lease.Tenant_Id = Id then
            raise Data_Error with "Tenant still has leases";
         end if;
      end loop;
      IMO.Database.Tenant.Delete (Id);
   end Delete_Tenant;

   function Get_Tenant_List return Tenant_Vectors.Vector is
     (IMO.Database.Tenant.Get_List);

end IMO.Core.Tenants;
