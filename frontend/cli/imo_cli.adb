with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;

procedure IMO_CLI is
begin
   IMO.Application.Initialize;

   Put_Line ("IMO CLI frontend (stub)");

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_CLI;
