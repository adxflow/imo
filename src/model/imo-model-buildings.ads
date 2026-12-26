with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Buildings is
   type Building_Record_Type is record
      Id          : Id_Type := No_Id;
      Property_Id : Id_Type := No_Id;
      Name        : Unbounded_String;
      Street      : Unbounded_String;
      Postal_Code : Unbounded_String;
      City        : Unbounded_String;
   end record;

   package Building_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Building_Record_Type);
end IMO.Model.Buildings;
