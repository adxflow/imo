with IMO.Core;

package body IMO.Application.SQLite is
   procedure Initialize (Filename : String) is
   begin
      Core.Initialize (Filename);
   end Initialize;
end IMO.Application.SQLite;
