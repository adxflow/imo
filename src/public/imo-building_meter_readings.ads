with IMO.Types; use IMO.Types;
with IMO.Model.Building_Meter_Readings; use IMO.Model.Building_Meter_Readings;
with IMO.Building_Meters; use IMO.Building_Meters;

package IMO.Building_Meter_Readings is
   subtype Building_Meter_Reading_Record_Type is Model.Building_Meter_Readings.Building_Meter_Reading_Record_Type;

   function "=" (Left, Right : Building_Meter_Reading_Record_Type) return Boolean
     renames Model.Building_Meter_Readings."=";

   type Building_Meter_Reading_Type is new Object_Type with private;

   procedure Create (Item : in out Building_Meter_Reading_Type; Building_Meter : Building_Meter_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Building_Meter_Id (Item : Building_Meter_Reading_Type) return Id_Type;
   function Get_Date (Item : Building_Meter_Reading_Type) return Time_Type;
   function Get_Value (Item : Building_Meter_Reading_Type) return Reading_Type;

   procedure Set_Date (Item : in out Building_Meter_Reading_Type; Value : Time_Type);
   procedure Set_Value (Item : in out Building_Meter_Reading_Type; Value : Reading_Type);

   package Building_Meter_Reading_Vectors renames Model.Building_Meter_Readings.Building_Meter_Reading_Vectors;
   type Building_Meter_Reading_List_Type is new Building_Meter_Reading_Vectors.Vector with null record;

   procedure Load (Item : in out Building_Meter_Reading_List_Type);
   procedure Load (Item : in out Building_Meter_Reading_List_Type; Building_Meter : Building_Meter_Type);
   procedure Load (Item : in out Building_Meter_Reading_List_Type; Building_Meter : Building_Meter_Record_Type);
   function Count (Item : Building_Meter_Reading_List_Type) return Natural;

private
   type Building_Meter_Reading_Type is new Object_Type with record
      Data : Building_Meter_Reading_Record_Type;
   end record;

   overriding function Stored_Id (Item : Building_Meter_Reading_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Building_Meter_Reading_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Building_Meter_Reading_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Building_Meter_Reading_Type; Key : Lifecycle_Key);
end IMO.Building_Meter_Readings;
