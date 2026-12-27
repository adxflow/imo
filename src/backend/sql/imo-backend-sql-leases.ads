private package IMO.Backend.SQL.Leases is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Lease_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Lease_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Lease_Vectors.Vector;
end IMO.Backend.SQL.Leases;
