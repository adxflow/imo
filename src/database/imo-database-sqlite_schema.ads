with NATDB.Backend;

private package IMO.Database.SQLite_Schema is
   procedure Initialize
     (DB : in out NATDB.Backend.Connection_Type'Class;
      Initial_Last_Id : Long_Long_Integer);
   function Last_Id (DB : in out NATDB.Backend.Connection_Type'Class)
      return Long_Long_Integer;
end IMO.Database.SQLite_Schema;
