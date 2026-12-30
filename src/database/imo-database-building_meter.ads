with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;

package IMO.Database.Building_Meter is
   procedure Save (Item : in out Building_Meter_Record_Type);
   function Get (Id : Id_Type) return Building_Meter_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Building_Meter_Vectors.Vector;
end IMO.Database.Building_Meter;
