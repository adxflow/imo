with Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Application.SQLite;
with IMO.Properties; use IMO.Properties;

procedure SQLite_Example is
   Properties : Property_List_Type;
   Property : Property_Type;
begin
   if Ada.Command_Line.Argument_Count /= 1 then
      Put_Line ("Usage: sqlite_example <demo-database.imo>");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;
   IMO.Application.SQLite.Initialize (Ada.Command_Line.Argument (1));
   Properties.Load;
   if Properties.Is_Empty then
      Property.Create;
      Property.Set_Name ("Example property");
      Property.Save;
      Properties.Load;
   end if;
   for Item of Properties loop
      Put_Line (To_String (Item.Name));
   end loop;
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end SQLite_Example;
