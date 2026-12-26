with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Buildings is
   type Building_Record_Type is tagged record
      Id          : Id_Type := No_Id;
      Property_Id : Id_Type := No_Id;
      Name        : Unbounded_String;
      Street      : Unbounded_String;
      Postal_Code : Unbounded_String;
      City        : Unbounded_String;
   end record;

   function Get_Id (Item : Building_Record_Type) return Id_Type is (Item.Id);
   function Get_Property_Id (Item : Building_Record_Type) return Id_Type is (Item.Property_Id);
   function Get_Name (Item : Building_Record_Type) return String is (To_String (Item.Name));
   function Get_Street (Item : Building_Record_Type) return String is (To_String (Item.Street));
   function Get_Postal_Code (Item : Building_Record_Type) return String is (To_String (Item.Postal_Code));
   function Get_City (Item : Building_Record_Type) return String is (To_String (Item.City));

   package Building_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Building_Record_Type);
end IMO.Model.Buildings;
