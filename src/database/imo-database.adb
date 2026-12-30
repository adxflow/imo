with Ada.Exceptions;
with Ada.Task_Identification; use Ada.Task_Identification;
with IMO.Database.Driver;

package body IMO.Database is
   Owner : Task_Id := Null_Task_Id;

   function Is_Initialized return Boolean is (Owner /= Null_Task_Id);

   procedure Require_Connection is
   begin
      if not Is_Initialized or else Owner /= Current_Task or else not Driver.Is_Open then
         raise State_Error with "IMO database is not initialized on this task";
      end if;
   end Require_Connection;

   function Connection return not null NATDB.Backend.Connection_Access is
   begin
      Require_Connection;
      return Driver.Connection;
   end Connection;

   procedure Begin_Write is
   begin
      Require_Connection;
      Driver.Begin_Write;
   end Begin_Write;

   procedure Initialize (Location : String; Use_Default : Boolean) is
   begin
      if Is_Initialized then
         raise State_Error with "IMO is already initialized";
      end if;
      if Use_Default then
         Driver.Open;
      else
         Driver.Open (Location);
      end if;
      Owner := Current_Task;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error |
               NATDB.Backend.Connection_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
   end Initialize;

   procedure Initialize is
   begin
      Initialize ("", Use_Default => True);
   end Initialize;

   procedure Initialize (Location : String) is
   begin
      Initialize (Location, Use_Default => False);
   end Initialize;

   procedure Shutdown is
   begin
      if Is_Initialized then
         if Owner /= Current_Task then
            raise State_Error with "IMO database belongs to another task";
         end if;
         Driver.Close;
         Owner := Null_Task_Id;
      end if;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Shutdown;
end IMO.Database;
