with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Billing is
   type Billing_Record_Type is record
      Id               : Id_Type := No_Id;
      Lease_Id         : Id_Type := No_Id;
      Start_Date       : Time_Type := No_Time;
      End_Date         : Time_Type := No_Time;
      Costs            : Amount_Type := 0.0;
      Prepayments      : Amount_Type := 0.0;
      Info             : Unbounded_String;
   end record;

   package Billing_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Billing_Record_Type);
end IMO.Model.Billing;
