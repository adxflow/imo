private package IMO.Backend.SQL.Deposits is
   procedure Save (DB : in out SQL_Drivers.Connection_Type'Class; Item : in out Deposit_Record_Type);
   function Get (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type) return Deposit_Record_Type;
   procedure Delete (DB : in out SQL_Drivers.Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out SQL_Drivers.Connection_Type'Class) return Deposit_Vectors.Vector;
end IMO.Backend.SQL.Deposits;
