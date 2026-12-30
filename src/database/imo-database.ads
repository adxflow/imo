with NATDB.Backend;

private package IMO.Database is
   procedure Initialize;
   procedure Initialize (Location : String);
   procedure Shutdown;
   function Is_Initialized return Boolean;

private
   subtype Statement_Type is NATDB.Backend.Statement_Type;

   function Connection return not null NATDB.Backend.Connection_Access;
   procedure Begin_Write;
   function Last_Inserted_Id return Id_Type;
end IMO.Database;
