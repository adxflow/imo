with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Rents is
   type Rent_Record_Type is record
      Id               : Id_Type := No_Id;
      Lease_Id         : Id_Type := No_Id;
      Month            : Time_Type := No_Time;
      Base_Rent        : Amount_Type := 0.0;
      Service_Charges  : Amount_Type := 0.0;
      Info             : Unbounded_String;
   end record;

   package Rent_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Rent_Record_Type);
end IMO.Model.Rents;
