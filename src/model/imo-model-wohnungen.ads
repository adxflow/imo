with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Model.Types;
with IMO.Model.Haeuser;

package IMO.Model.Wohnungen is
   use Ada.Strings.Unbounded;

   subtype Wohnung_Id_Type is IMO.Model.Types.Id_Type;
   subtype Flaeche_Type is IMO.Model.Types.Flaeche_Type;

   type Wohnung_Record_Type is tagged record
      Id      : Wohnung_Id_Type := IMO.Model.Types.No_Id;
      Haus_Id : IMO.Model.Haeuser.Haus_Id_Type := IMO.Model.Types.No_Id;
      Name    : Unbounded_String;
      Flaeche : Flaeche_Type := 0.0;
   end record;

   function Get_Id (Item : Wohnung_Record_Type) return Wohnung_Id_Type is (Item.Id);
   function Get_Haus_Id (Item : Wohnung_Record_Type)
      return IMO.Model.Haeuser.Haus_Id_Type is (Item.Haus_Id);
   function Get_Name (Item : Wohnung_Record_Type) return String is (To_String (Item.Name));
   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type is (Item.Flaeche);

   package Wohnung_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Wohnung_Record_Type);
end IMO.Model.Wohnungen;
