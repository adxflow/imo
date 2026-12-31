with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Application.SQLite;
with IMO.GUI.Main;

procedure GUI_SQLite_Main is
   Filename : constant String := "demo.db";

   procedure Usage is
   begin
      Put_Line ("Usage: imo_gui_sqlite [demo.db]");
      Put_Line ("Always opens demo.db in the current directory.");
   end Usage;
begin
   -- Keep the old explicit demo.db invocation compatible, but do not
   -- allow this executable to select a different database.
   if Ada.Command_Line.Argument_Count = 1 then
      declare
         Argument : constant String := Ada.Command_Line.Argument (1);
      begin
         if Argument = "-h" or else Argument = "--help" then
            Usage;
            return;
         elsif Argument /= Filename then
            Usage;
            Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
            return;
         end if;
      end;
   elsif Ada.Command_Line.Argument_Count /= 0 then
      Usage;
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   IMO.Application.SQLite.Initialize (Filename);
   IMO.GUI.Main.Run ("SQLite: " & Filename);
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end GUI_SQLite_Main;
