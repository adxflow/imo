with IMO.Model.Building_Meter_Readings; use IMO.Model.Building_Meter_Readings;

package IMO.Database.Building_Meter_Reading is
   procedure Save (Item : in out Building_Meter_Reading_Record_Type);
   function Get (Id : Id_Type) return Building_Meter_Reading_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Building_Meter_Reading_Vectors.Vector;
end IMO.Database.Building_Meter_Reading;
