with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;

procedure IMO_Web is
begin
   IMO.Application.Initialize;

   Put_Line ("IMO Web frontend (stub)");

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_Web;
