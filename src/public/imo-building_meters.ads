with IMO.Types; use IMO.Types;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;
with IMO.Buildings; use IMO.Buildings;
with IMO.Metertypes; use IMO.Metertypes;

package IMO.Building_Meters is
   subtype Building_Meter_Record_Type is Model.Building_Meters.Building_Meter_Record_Type;

   function "=" (Left, Right : Building_Meter_Record_Type) return Boolean
     renames Model.Building_Meters."=";

   type Building_Meter_Type is tagged limited private;

   procedure Create (Item : in out Building_Meter_Type; Building : Building_Type; Metertype : Metertype_Type);
   procedure Open   (Item : in out Building_Meter_Type; Id : Id_Type);
   procedure Save   (Item : in out Building_Meter_Type);
   procedure Delete (Item : in out Building_Meter_Type);

   function Get_Id (Item : Building_Meter_Type) return Id_Type;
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
   type Building_Meter_Type is tagged limited record
      Session : Session_Type := No_Session;
      Data    : Building_Meter_Record_Type;
   end record;
end IMO.Building_Meters;
