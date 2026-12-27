with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Application.SQLite;
with GUI.Main;

procedure GUI_SQLite_Main is
   procedure Usage is
   begin
      Put_Line ("Usage: imo_gui_sqlite <database-file>");
   end Usage;
begin
   if Ada.Command_Line.Argument_Count /= 1 then
      Usage;
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;
   declare
      Filename : constant String := Ada.Command_Line.Argument (1);
   begin
      if Filename = "-h" or else Filename = "--help" then
         Usage;
         return;
      elsif Filename = "" then
         Usage;
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
         return;
      end if;
      IMO.Application.SQLite.Initialize (Filename);
      GUI.Main.Run ("SQLite: " & Filename);
      IMO.Application.Shutdown;
   end;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end GUI_SQLite_Main;
