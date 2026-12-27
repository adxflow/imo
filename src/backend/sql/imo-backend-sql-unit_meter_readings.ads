private package IMO.Backend.SQL.Unit_Meter_Readings is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Unit_Meter_Reading_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Unit_Meter_Reading_Vectors.Vector;
end IMO.Backend.SQL.Unit_Meter_Readings;
