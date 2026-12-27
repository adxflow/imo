with IMO.Types; use IMO.Types;
with IMO.Model.Properties; use IMO.Model.Properties;

package IMO.Properties is
   subtype Property_Record_Type is Model.Properties.Property_Record_Type;

   function "=" (Left, Right : Property_Record_Type) return Boolean
     renames Model.Properties."=";

   type Property_Type is new Object_Type with private;

   procedure Create (Item : in out Property_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Name (Item : Property_Type) return String;

   procedure Set_Name (Item : in out Property_Type; Value : String);

   package Property_Vectors renames Model.Properties.Property_Vectors;

   type Property_List_Type is new Property_Vectors.Vector with null record;

   procedure Load (Item : in out Property_List_Type);
   function Count (Item : Property_List_Type) return Natural;

private
   type Property_Type is new Object_Type with record
      Data : Property_Record_Type;
   end record;

   overriding function Stored_Id (Item : Property_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Property_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Property_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Property_Type; Key : Lifecycle_Key);
end IMO.Properties;
