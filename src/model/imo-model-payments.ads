with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Payments is
   type Payment_Record_Type is record
      Id               : Id_Type := No_Id;
      Lease_Id         : Id_Type := No_Id;
      Date             : Time_Type := No_Time;
      Amount           : Amount_Type := 0.0;
      Reference        : Unbounded_String;
      Info             : Unbounded_String;
   end record;

   package Payment_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Payment_Record_Type);
end IMO.Model.Payments;
