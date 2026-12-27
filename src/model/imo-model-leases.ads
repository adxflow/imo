with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Leases is
   type Lease_Record_Type is record
      Id               : Id_Type := No_Id;
      Unit_Id          : Id_Type := No_Id;
      Tenant_Id        : Id_Type := No_Id;
      Start_Date       : Time_Type := No_Time;
      End_Date         : Time_Type := No_Time;
      Base_Rent        : Amount_Type := 0.0;
      Service_Charges  : Amount_Type := 0.0;
      Deposit          : Amount_Type := 0.0;
      Info             : Unbounded_String;
   end record;

   package Lease_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Lease_Record_Type);
end IMO.Model.Leases;
