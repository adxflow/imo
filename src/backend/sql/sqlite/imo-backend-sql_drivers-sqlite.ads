with System;

package IMO.Backend.SQL_Drivers.SQLite is
   type SQLite_Type is new Connection_Type with private;

   procedure Open (DB : in out SQLite_Type; Filename : String);
   overriding function Is_Open (DB : SQLite_Type) return Boolean;
   overriding procedure Close (DB : in out SQLite_Type);

   overriding procedure Execute (DB : in out SQLite_Type; Command : String);
   overriding procedure Prepare (DB : in out SQLite_Type; Command : String);
   overriding procedure Release (DB : in out SQLite_Type);
   overriding procedure Bind_Integer
     (DB : in out SQLite_Type; Index : Positive; Value : Long_Long_Integer);
   overriding procedure Bind_Text
     (DB : in out SQLite_Type; Index : Positive; Value : String);
   overriding function Step (DB : in out SQLite_Type) return Step_Result;
   overriding function Get_Integer (DB : SQLite_Type; Column : Natural) return Long_Long_Integer;
   overriding function Get_Text (DB : SQLite_Type; Column : Natural) return String;
   overriding function Changes (DB : SQLite_Type) return Natural;

   overriding procedure Begin_Write (DB : in out SQLite_Type);
   overriding procedure Commit_Write (DB : in out SQLite_Type);
   overriding procedure Rollback_Write (DB : in out SQLite_Type);

private
   type SQLite_Type is new Connection_Type with record
      Handle : System.Address := System.Null_Address;
      Stmt   : System.Address := System.Null_Address;
      At_Row : Boolean := False;
   end record;
end IMO.Backend.SQL_Drivers.SQLite;
