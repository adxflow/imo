with IMO.Types; use IMO.Types;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;

package IMO.Unit_Meters is
   subtype Unit_Meter_Record_Type is Model.Unit_Meters.Unit_Meter_Record_Type;

   function "=" (Left, Right : Unit_Meter_Record_Type) return Boolean
     renames Model.Unit_Meters."=";

   type Unit_Meter_Type is tagged limited private;

   procedure Create (Item : in out Unit_Meter_Type; Unit : Unit_Type; Metertype : Metertype_Type);
   procedure Open   (Item : in out Unit_Meter_Type; Id : Id_Type);
   procedure Save   (Item : in out Unit_Meter_Type);
   procedure Delete (Item : in out Unit_Meter_Type);

   function Get_Id (Item : Unit_Meter_Type) return Id_Type;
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
   type Unit_Meter_Type is tagged limited record
      Session : Session_Type := No_Session;
      Data    : Unit_Meter_Record_Type;
   end record;
end IMO.Unit_Meters;
