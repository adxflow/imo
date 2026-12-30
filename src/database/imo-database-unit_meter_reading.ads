with IMO.Model.Unit_Meter_Readings; use IMO.Model.Unit_Meter_Readings;

package IMO.Database.Unit_Meter_Reading is
   procedure Save (Item : in out Unit_Meter_Reading_Record_Type);
   function Get (Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Unit_Meter_Reading_Vectors.Vector;
end IMO.Database.Unit_Meter_Reading;
