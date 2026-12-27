with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Tenants is
   type Tenant_Record_Type is record
      Id               : Id_Type := No_Id;
      Salutation       : Unbounded_String;
      First_Name       : Unbounded_String;
      Last_Name        : Unbounded_String;
      Email            : Unbounded_String;
      Phone            : Unbounded_String;
      Account_Name     : Unbounded_String;
      IBAN             : Unbounded_String;
      BIC              : Unbounded_String;
      Info             : Unbounded_String;
   end record;

   package Tenant_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Tenant_Record_Type);
end IMO.Model.Tenants;
