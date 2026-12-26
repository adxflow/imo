with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;

package IMO.Core.Building_Meters is
   procedure Save_Building_Meter (Item : in out Building_Meter_Record_Type);
   function Get_Building_Meter (Id : Id_Type) return Building_Meter_Record_Type;
   procedure Delete_Building_Meter (Id : Id_Type);
   function Get_Building_Meter_List return Building_Meter_Vectors.Vector;
   procedure Require_Building_Meter (Id : Id_Type);
   function Get_Building_Meter_List_From_Building_Id
     (Building_Id : Id_Type) return Building_Meter_Vectors.Vector;
end IMO.Core.Building_Meters;
