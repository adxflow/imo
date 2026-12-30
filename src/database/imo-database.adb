with Ada.Exceptions;
with Ada.Task_Identification; use Ada.Task_Identification;
with NATDB.Backend.Selected;
with IMO.Database.SQLite_Schema;

package body IMO.Database is
   DB : aliased NATDB.Backend.Selected.Database_Type;
   Owner : Task_Id := Null_Task_Id;
   Temporary : Boolean := False;
   Temporary_Last_Id : Long_Long_Integer := 0;

   function Is_Initialized return Boolean is (Owner /= Null_Task_Id);

   function Connection return not null NATDB.Backend.Connection_Access is
   begin
      if not Is_Initialized or else Owner /= Current_Task or else not DB.Is_Open then
         raise State_Error with "IMO database is not initialized on this task";
      end if;
      return DB'Access;
   end Connection;

   procedure Begin_Write is
      Active : NATDB.Backend.Connection_Type'Class renames Connection.all;
   begin
      -- SQLite obtains its writer reservation before reading or writing.
      Active.Execute ("BEGIN IMMEDIATE");
   end Begin_Write;

   procedure Initialize (Filename : String := ":memory:") is
   begin
      if Is_Initialized then
         raise State_Error with "IMO is already initialized";
      end if;
      if Filename = "" then
         raise Data_Error with "Empty database filename";
      end if;
      DB.Open (Filename);
      begin
         SQLite_Schema.Initialize
           (DB, (if Filename = ":memory:" then Temporary_Last_Id else 0));
      exception
         when others =>
            DB.Close;
            raise;
      end;
      Temporary := Filename = ":memory:";
      Owner := Current_Task;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error |
               NATDB.Backend.Connection_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
   end Initialize;

   procedure Shutdown is
   begin
      if Is_Initialized then
         if Owner /= Current_Task then
            raise State_Error with "IMO database belongs to another task";
         end if;
         if Temporary then
            Temporary_Last_Id := SQLite_Schema.Last_Id (DB);
         end if;
         DB.Close;
         Owner := Null_Task_Id;
         Temporary := False;
      end if;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Shutdown;
end IMO.Database;
