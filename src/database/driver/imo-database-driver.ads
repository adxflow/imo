with NATDB.Backend;

-- Compile-time selected application-specific database composition.
-- Open returns only after validating or creating the schema.
private package IMO.Database.Driver is
   procedure Open;
   procedure Open (Location : String);
   procedure Close;
   function Is_Open return Boolean;

   function Connection return not null NATDB.Backend.Connection_Access;
   procedure Begin_Write;
end IMO.Database.Driver;
