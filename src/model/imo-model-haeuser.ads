with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Model.Types;

package IMO.Model.Haeuser is
   use Ada.Strings.Unbounded;

   subtype Haus_Id_Type is IMO.Model.Types.Id_Type;

   type Haus_Record_Type is tagged record
      Id      : Haus_Id_Type := IMO.Model.Types.No_Id;
      Name    : Unbounded_String;
      Strasse : Unbounded_String;
      PLZ     : Unbounded_String;
      Ort     : Unbounded_String;
   end record;

   function Get_Id (Item : Haus_Record_Type) return Haus_Id_Type is (Item.Id);
   function Get_Name (Item : Haus_Record_Type) return String is (To_String (Item.Name));
   function Get_Strasse (Item : Haus_Record_Type) return String is (To_String (Item.Strasse));
   function Get_PLZ (Item : Haus_Record_Type) return String is (To_String (Item.PLZ));
   function Get_Ort (Item : Haus_Record_Type) return String is (To_String (Item.Ort));

   package Haus_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Haus_Record_Type);
end IMO.Model.Haeuser;
