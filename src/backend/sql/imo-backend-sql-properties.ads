private package IMO.Backend.SQL.Properties is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Property_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Property_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Property_Vectors.Vector;
end IMO.Backend.SQL.Properties;
