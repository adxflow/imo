with Ada.Command_Line;
with Ada.Directories;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Application.SQLite;
with Rental_Test_Data;

procedure Test_Rental_SQLite is
begin
   if Ada.Command_Line.Argument_Count /= 1 then
      raise Program_Error with "Supply a fresh test database";
   end if;
   declare
      Path : constant String := Ada.Command_Line.Argument (1);
   begin
      if Path = "" or else Path = ":memory:" or else Ada.Directories.Exists (Path) then
         raise Program_Error with "Refusing to overwrite an existing database";
      end if;
      IMO.Application.SQLite.Initialize (Path);
      Rental_Test_Data.Exercise;
      IMO.Application.Shutdown;
      IMO.Application.SQLite.Initialize (Path);
      Rental_Test_Data.Verify;
      IMO.Application.Shutdown;
   end;
   Put_Line ("PASS: test_rental_sqlite");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Rental_SQLite;
