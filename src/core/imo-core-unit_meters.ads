with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;

package IMO.Core.Unit_Meters is
   procedure Save_Unit_Meter (Item : in out Unit_Meter_Record_Type);
   function Get_Unit_Meter (Id : Id_Type) return Unit_Meter_Record_Type;
   procedure Delete_Unit_Meter (Id : Id_Type);
   function Get_Unit_Meter_List return Unit_Meter_Vectors.Vector;
   procedure Require_Unit_Meter (Id : Id_Type);
   function Get_Unit_Meter_List_From_Unit_Id
     (Unit_Id : Id_Type) return Unit_Meter_Vectors.Vector;
end IMO.Core.Unit_Meters;
