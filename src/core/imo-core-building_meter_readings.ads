with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Building_Meter_Readings; use IMO.Model.Building_Meter_Readings;

package IMO.Core.Building_Meter_Readings is
   procedure Save_Building_Meter_Reading (Item : in out Building_Meter_Reading_Record_Type);
   function Get_Building_Meter_Reading (Id : Id_Type) return Building_Meter_Reading_Record_Type;
   procedure Delete_Building_Meter_Reading (Id : Id_Type);
   function Get_Building_Meter_Reading_List return Building_Meter_Reading_Vectors.Vector;
   function Get_Building_Meter_Reading_List_From_Building_Meter_Id
     (Building_Meter_Id : Id_Type) return Building_Meter_Reading_Vectors.Vector;
end IMO.Core.Building_Meter_Readings;
