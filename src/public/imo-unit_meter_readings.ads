with IMO.Types; use IMO.Types;
with IMO.Model.Unit_Meter_Readings; use IMO.Model.Unit_Meter_Readings;
with IMO.Unit_Meters; use IMO.Unit_Meters;

package IMO.Unit_Meter_Readings is
   subtype Unit_Meter_Reading_Record_Type is Model.Unit_Meter_Readings.Unit_Meter_Reading_Record_Type;

   function "=" (Left, Right : Unit_Meter_Reading_Record_Type) return Boolean
     renames Model.Unit_Meter_Readings."=";

   type Unit_Meter_Reading_Type is new Object_Type with private;

   procedure Create (Item : in out Unit_Meter_Reading_Type; Unit_Meter : Unit_Meter_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Unit_Meter_Id (Item : Unit_Meter_Reading_Type) return Id_Type;
   function Get_Date (Item : Unit_Meter_Reading_Type) return Time_Type;
   function Get_Value (Item : Unit_Meter_Reading_Type) return Reading_Type;

   procedure Set_Date (Item : in out Unit_Meter_Reading_Type; Value : Time_Type);
   procedure Set_Value (Item : in out Unit_Meter_Reading_Type; Value : Reading_Type);

   package Unit_Meter_Reading_Vectors renames Model.Unit_Meter_Readings.Unit_Meter_Reading_Vectors;
   type Unit_Meter_Reading_List_Type is new Unit_Meter_Reading_Vectors.Vector with null record;

   procedure Load (Item : in out Unit_Meter_Reading_List_Type);
   procedure Load (Item : in out Unit_Meter_Reading_List_Type; Unit_Meter : Unit_Meter_Type);
   procedure Load (Item : in out Unit_Meter_Reading_List_Type; Unit_Meter : Unit_Meter_Record_Type);
   function Count (Item : Unit_Meter_Reading_List_Type) return Natural;

private
   type Unit_Meter_Reading_Type is new Object_Type with record
      Data : Unit_Meter_Reading_Record_Type;
   end record;

   overriding function Stored_Id (Item : Unit_Meter_Reading_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Unit_Meter_Reading_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Unit_Meter_Reading_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Unit_Meter_Reading_Type; Key : Lifecycle_Key);
end IMO.Unit_Meter_Readings;
