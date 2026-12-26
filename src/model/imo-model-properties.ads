with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Properties is
   type Property_Record_Type is record
      Id   : Id_Type := No_Id;
      Name : Unbounded_String;
   end record;

   package Property_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Property_Record_Type);
end IMO.Model.Properties;
