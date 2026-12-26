with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Units is
   subtype Area_Type is IMO.Model.Types.Area_Type;

   type Unit_Record_Type is record
      Id          : Id_Type := No_Id;
      Building_Id : Id_Type := No_Id;
      Name        : Unbounded_String;
      Area        : Area_Type := 0.0;
      Floor       : Integer := 0;
      Info        : Unbounded_String;
   end record;

   package Unit_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Unit_Record_Type);
end IMO.Model.Units;
