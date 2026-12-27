package IMO.Application.SQLite is
   -- Optional persistent composition. Use the normal Application.Shutdown
   -- to close the connection without deleting any stored records.
   procedure Initialize (Filename : String);
end IMO.Application.SQLite;
