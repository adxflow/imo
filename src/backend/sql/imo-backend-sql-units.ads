private package IMO.Backend.SQL.Units is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Unit_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Unit_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Unit_Vectors.Vector;
end IMO.Backend.SQL.Units;
