with IMO.Types; use IMO.Types;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;

package IMO.Unit_Meters is
   subtype Unit_Meter_Record_Type is Model.Unit_Meters.Unit_Meter_Record_Type;

   function "=" (Left, Right : Unit_Meter_Record_Type) return Boolean
     renames Model.Unit_Meters."=";

   type Unit_Meter_Type is new Object_Type with private;

   procedure Create (Item : in out Unit_Meter_Type; Unit : Unit_Type; Metertype : Metertype_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Unit_Id (Item : Unit_Meter_Type) return Id_Type;
   function Get_Metertype_Id (Item : Unit_Meter_Type) return Id_Type;
   function Get_Number (Item : Unit_Meter_Type) return String;
   function Get_Installed_At (Item : Unit_Meter_Type) return Time_Type;
   function Get_Removed_At (Item : Unit_Meter_Type) return Time_Type;
   function Get_Info (Item : Unit_Meter_Type) return String;

   procedure Set_Number (Item : in out Unit_Meter_Type; Value : String);
   procedure Set_Installed_At (Item : in out Unit_Meter_Type; Value : Time_Type);
   procedure Set_Removed_At (Item : in out Unit_Meter_Type; Value : Time_Type);
   procedure Set_Info (Item : in out Unit_Meter_Type; Value : String);

   package Unit_Meter_Vectors renames Model.Unit_Meters.Unit_Meter_Vectors;
   type Unit_Meter_List_Type is new Unit_Meter_Vectors.Vector with null record;

   procedure Load (Item : in out Unit_Meter_List_Type);
   procedure Load (Item : in out Unit_Meter_List_Type; Unit : Unit_Type);
   procedure Load (Item : in out Unit_Meter_List_Type; Unit : Unit_Record_Type);
   function Count (Item : Unit_Meter_List_Type) return Natural;

private
   type Unit_Meter_Type is new Object_Type with record
      Data : Unit_Meter_Record_Type;
   end record;

   overriding function Stored_Id (Item : Unit_Meter_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Unit_Meter_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Unit_Meter_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Unit_Meter_Type; Key : Lifecycle_Key);
end IMO.Unit_Meters;
