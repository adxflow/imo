with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;

package IMO.Database.Unit_Meter is
   procedure Save (Item : in out Unit_Meter_Record_Type);
   function Get (Id : Id_Type) return Unit_Meter_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Unit_Meter_Vectors.Vector;
end IMO.Database.Unit_Meter;
