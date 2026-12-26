with IMO.Types; use IMO.Types;
with IMO.Model.Metertypes; use IMO.Model.Metertypes;

package IMO.Metertypes is
   subtype Metertype_Record_Type is Model.Metertypes.Metertype_Record_Type;

   function "=" (Left, Right : Metertype_Record_Type) return Boolean
     renames Model.Metertypes."=";

   type Metertype_Type is tagged limited private;

   procedure Create (Item : in out Metertype_Type);
   procedure Open   (Item : in out Metertype_Type; Id : Id_Type);
   procedure Save   (Item : in out Metertype_Type);
   procedure Delete (Item : in out Metertype_Type);

   function Get_Id (Item : Metertype_Type) return Id_Type;
   function Get_Name (Item : Metertype_Type) return String;
   function Get_Unit (Item : Metertype_Type) return String;

   procedure Set_Name (Item : in out Metertype_Type; Value : String);
   procedure Set_Unit (Item : in out Metertype_Type; Value : String);

   package Metertype_Vectors renames Model.Metertypes.Metertype_Vectors;
   type Metertype_List_Type is new Metertype_Vectors.Vector with null record;

   procedure Load (Item : in out Metertype_List_Type);
   function Count (Item : Metertype_List_Type) return Natural;

private
   type Metertype_Type is tagged limited record
      Session : Session_Type := No_Session;
      Data    : Metertype_Record_Type;
   end record;
end IMO.Metertypes;
