with IMO.Model.Types; use IMO.Model.Types;

package body IMO.Core.Tenants is

   procedure Save_Tenant (Item : in out Tenant_Record_Type) is
   begin
      Validate_Name (Item.Last_Name);
      Driver.all.Save_Tenant (Item);
   end Save_Tenant;

   function Get_Tenant (Id : Id_Type) return Tenant_Record_Type is
     (Driver.all.Get_Tenant (Id));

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
      for Lease of Driver.all.Get_Lease_List loop
         if Lease.Tenant_Id = Id then
            raise Data_Error with "Tenant still has leases";
         end if;
      end loop;
      Driver.all.Delete_Tenant (Id);
   end Delete_Tenant;

   function Get_Tenant_List return Tenant_Vectors.Vector is
     (Driver.all.Get_Tenant_List);

end IMO.Core.Tenants;
