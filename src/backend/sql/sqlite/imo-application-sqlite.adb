with IMO.Core;
with IMO.Backend.SQL;
with IMO.Backend.SQL.SQLite_Schema;
with IMO.Backend.SQL_Drivers.SQLite;

package body IMO.Application.SQLite is
   DB : aliased Backend.SQL_Drivers.SQLite.SQLite_Type;
   Store : aliased Backend.SQL.SQL_Type;

   procedure Initialize (Filename : String) is
   begin
      if Core.Is_Initialized then
         raise State_Error with "IMO is already initialized";
      end if;
      DB.Open (Filename);
      begin
         Backend.SQL.SQLite_Schema.Initialize (DB);
         Store.Configure (DB'Access);
         Core.Initialize (Store'Access);
      exception
         when others =>
            Store.Shutdown;
            DB.Close;
            raise;
      end;
   end Initialize;
end IMO.Application.SQLite;
