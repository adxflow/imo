with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Model.Types;

package IMO.Model.Properties is
   use Ada.Strings.Unbounded;

   subtype Property_Id_Type is IMO.Model.Types.Id_Type;

   type Property_Record_Type is tagged record
      Id   : Property_Id_Type := IMO.Model.Types.No_Id;
      Name : Unbounded_String;
   end record;

   function Get_Id (Item : Property_Record_Type) return Property_Id_Type is (Item.Id);
   function Get_Name (Item : Property_Record_Type) return String is (To_String (Item.Name));

   package Property_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Property_Record_Type);
end IMO.Model.Properties;
