with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with IMO.Units;
with IMO.Tenants;
with IMO.Leases;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Components.Lease_Selector is
   procedure Load (Field : in out IMO.GUI.Components.Selector.Selector_Field_Type) is
      Units : IMO.Units.Unit_List_Type;
      Tenants : IMO.Tenants.Tenant_List_Type;
      Leases : IMO.Leases.Lease_List_Type;

      function Unit_Name (Id : Id_Type) return String is
      begin
         for Item of Units loop
            if Item.Id = Id then return To_String (Item.Name); end if;
         end loop;
         return "#" & Image (Id);
      end Unit_Name;

      function Tenant_Name (Id : Id_Type) return String is
      begin
         for Item of Tenants loop
            if Item.Id = Id then
               return To_String (Item.Last_Name) & ", " & To_String (Item.First_Name);
            end if;
         end loop;
         return "#" & Image (Id);
      end Tenant_Name;
   begin
      Units.Load;
      Tenants.Load;
      Leases.Load;
      Field.Clear;
      for Item of Leases loop
         Field.Add_Item (Item.Id, Unit_Name (Item.Unit_Id) & " | " &
                         Tenant_Name (Item.Tenant_Id) & " | " &
                         Date_Image (Item.Start_Date) & " (#" & Image (Item.Id) & ")");
      end loop;
   end Load;
end IMO.GUI.Components.Lease_Selector;
