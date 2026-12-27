with IMO.Types; use IMO.Types;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;
with IMO.Buildings; use IMO.Buildings;
with IMO.Metertypes; use IMO.Metertypes;

package IMO.Building_Meters is
   subtype Building_Meter_Record_Type is Model.Building_Meters.Building_Meter_Record_Type;

   function "=" (Left, Right : Building_Meter_Record_Type) return Boolean
     renames Model.Building_Meters."=";

   type Building_Meter_Type is new Object_Type with private;

   procedure Create (Item : in out Building_Meter_Type; Building : Building_Type; Metertype : Metertype_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Building_Id (Item : Building_Meter_Type) return Id_Type;
   function Get_Metertype_Id (Item : Building_Meter_Type) return Id_Type;
   function Get_Number (Item : Building_Meter_Type) return String;
   function Get_Installed_At (Item : Building_Meter_Type) return Time_Type;
   function Get_Removed_At (Item : Building_Meter_Type) return Time_Type;
   function Get_Info (Item : Building_Meter_Type) return String;

   procedure Set_Number (Item : in out Building_Meter_Type; Value : String);
   procedure Set_Installed_At (Item : in out Building_Meter_Type; Value : Time_Type);
   procedure Set_Removed_At (Item : in out Building_Meter_Type; Value : Time_Type);
   procedure Set_Info (Item : in out Building_Meter_Type; Value : String);

   package Building_Meter_Vectors renames Model.Building_Meters.Building_Meter_Vectors;
   type Building_Meter_List_Type is new Building_Meter_Vectors.Vector with null record;

   procedure Load (Item : in out Building_Meter_List_Type);
   procedure Load (Item : in out Building_Meter_List_Type; Building : Building_Type);
   procedure Load (Item : in out Building_Meter_List_Type; Building : Building_Record_Type);
   function Count (Item : Building_Meter_List_Type) return Natural;

private
   type Building_Meter_Type is new Object_Type with record
      Data : Building_Meter_Record_Type;
   end record;

   overriding function Stored_Id (Item : Building_Meter_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Building_Meter_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Building_Meter_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Building_Meter_Type; Key : Lifecycle_Key);
end IMO.Building_Meters;
