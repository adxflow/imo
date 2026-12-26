with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Unit_Meter_Readings; use IMO.Model.Unit_Meter_Readings;

package IMO.Core.Unit_Meter_Readings is
   procedure Save_Unit_Meter_Reading (Item : in out Unit_Meter_Reading_Record_Type);
   function Get_Unit_Meter_Reading (Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   procedure Delete_Unit_Meter_Reading (Id : Id_Type);
   function Get_Unit_Meter_Reading_List return Unit_Meter_Reading_Vectors.Vector;
   function Get_Unit_Meter_Reading_List_From_Unit_Meter_Id
     (Unit_Meter_Id : Id_Type) return Unit_Meter_Reading_Vectors.Vector;
end IMO.Core.Unit_Meter_Readings;
