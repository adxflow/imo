with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;

procedure IMO_NAT is
begin
   IMO.Application.Initialize;

   Put_Line ("IMO NAT frontend (stub)");

   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_NAT;
