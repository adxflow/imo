with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Model.Types;
with IMO.Model.Buildings;

package IMO.Model.Units is
   use Ada.Strings.Unbounded;

   subtype Unit_Id_Type is IMO.Model.Types.Id_Type;
   subtype Area_Type is IMO.Model.Types.Area_Type;

   type Unit_Record_Type is tagged record
      Id          : Unit_Id_Type := IMO.Model.Types.No_Id;
      Building_Id : IMO.Model.Buildings.Building_Id_Type := IMO.Model.Types.No_Id;
      Name        : Unbounded_String;
      Area        : Area_Type := 0.0;
      Floor       : Integer := 0;
   end record;

   function Get_Id (Item : Unit_Record_Type) return Unit_Id_Type is (Item.Id);
   function Get_Building_Id (Item : Unit_Record_Type)
      return IMO.Model.Buildings.Building_Id_Type is (Item.Building_Id);
   function Get_Name (Item : Unit_Record_Type) return String is (To_String (Item.Name));
   function Get_Area (Item : Unit_Record_Type) return Area_Type is (Item.Area);
   function Get_Floor (Item : Unit_Record_Type) return Integer is (Item.Floor);

   package Unit_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Unit_Record_Type);
end IMO.Model.Units;
