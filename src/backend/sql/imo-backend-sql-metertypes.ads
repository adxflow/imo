private package IMO.Backend.SQL.Metertypes is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Metertype_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Metertype_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Metertype_Vectors.Vector;
end IMO.Backend.SQL.Metertypes;
