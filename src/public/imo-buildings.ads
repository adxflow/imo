with IMO.Types; use IMO.Types;
with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Properties; use IMO.Properties;

package IMO.Buildings is
   subtype Building_Record_Type is Model.Buildings.Building_Record_Type;

   function "=" (Left, Right : Building_Record_Type) return Boolean
     renames Model.Buildings."=";

   type Building_Type is new Object_Type with private;

   procedure Create (Item : in out Building_Type; Property : Property_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Property_Id (Item : Building_Type) return Id_Type;
   function Get_Name        (Item : Building_Type) return String;
   function Get_Street      (Item : Building_Type) return String;
   function Get_Postal_Code (Item : Building_Type) return String;
   function Get_City        (Item : Building_Type) return String;

   procedure Set_Name        (Item : in out Building_Type; Value : String);
   procedure Set_Street      (Item : in out Building_Type; Value : String);
   procedure Set_Postal_Code (Item : in out Building_Type; Value : String);
   procedure Set_City        (Item : in out Building_Type; Value : String);

   package Building_Vectors renames Model.Buildings.Building_Vectors;

   type Building_List_Type is new Building_Vectors.Vector with null record;

   procedure Load (Item : in out Building_List_Type);
   procedure Load (Item : in out Building_List_Type; Property : Property_Type);
   procedure Load (Item : in out Building_List_Type; Property : Property_Record_Type);
   function Count (Item : Building_List_Type) return Natural;

private
   type Building_Type is new Object_Type with record
      Data : Building_Record_Type;
   end record;

   overriding function Stored_Id (Item : Building_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Building_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Building_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Building_Type; Key : Lifecycle_Key);
end IMO.Buildings;
