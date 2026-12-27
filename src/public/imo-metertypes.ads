with IMO.Types; use IMO.Types;
with IMO.Model.Metertypes; use IMO.Model.Metertypes;

package IMO.Metertypes is
   subtype Metertype_Record_Type is Model.Metertypes.Metertype_Record_Type;

   function "=" (Left, Right : Metertype_Record_Type) return Boolean
     renames Model.Metertypes."=";

   type Metertype_Type is new Object_Type with private;

   procedure Create (Item : in out Metertype_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Name (Item : Metertype_Type) return String;
   function Get_Unit (Item : Metertype_Type) return String;

   procedure Set_Name (Item : in out Metertype_Type; Value : String);
   procedure Set_Unit (Item : in out Metertype_Type; Value : String);

   package Metertype_Vectors renames Model.Metertypes.Metertype_Vectors;
   type Metertype_List_Type is new Metertype_Vectors.Vector with null record;

   procedure Load (Item : in out Metertype_List_Type);
   function Count (Item : Metertype_List_Type) return Natural;

private
   type Metertype_Type is new Object_Type with record
      Data : Metertype_Record_Type;
   end record;

   overriding function Stored_Id (Item : Metertype_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Metertype_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Metertype_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Metertype_Type; Key : Lifecycle_Key);
end IMO.Metertypes;
