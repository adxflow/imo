with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Metertypes is
   type Metertype_Record_Type is record
      Id   : Id_Type := No_Id;
      Name : Unbounded_String;
      Unit : Unbounded_String;
   end record;

   package Metertype_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Metertype_Record_Type);
end IMO.Model.Metertypes;
