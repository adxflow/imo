private package IMO.Backend.SQL.Tenants is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Tenant_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Tenant_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Tenant_Vectors.Vector;
end IMO.Backend.SQL.Tenants;
