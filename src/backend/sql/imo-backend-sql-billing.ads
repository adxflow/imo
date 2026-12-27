private package IMO.Backend.SQL.Billing is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Billing_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Billing_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Billing_Vectors.Vector;
end IMO.Backend.SQL.Billing;
