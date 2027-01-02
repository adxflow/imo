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
      Bank_Transaction_Id : Id_Type := No_Id;
   end record;

   type Assignment_Result_Type is record
      Created        : Natural := 0;
      Already_Linked : Natural := 0;
      Manual_Match   : Natural := 0;
      Unmatched      : Natural := 0;
      Ambiguous      : Natural := 0;
      Ineligible     : Natural := 0;
   end record;

   package Payment_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Payment_Record_Type);
end IMO.Model.Payments;
