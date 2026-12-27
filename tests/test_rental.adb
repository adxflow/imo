with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with Rental_Test_Data;

procedure Test_Rental is
begin
   IMO.Application.Initialize;
   Rental_Test_Data.Exercise;
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_rental");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Rental;
