private package IMO.Backend.SQL.Rents is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Rent_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Rent_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Rent_Vectors.Vector;
end IMO.Backend.SQL.Rents;
