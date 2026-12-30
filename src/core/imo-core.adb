with IMO.Database;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Task_Identification; use Ada.Task_Identification;

package body IMO.Core is
   Owner   : Task_Id := Null_Task_Id;
   Current : Session_Type := No_Session;

   function Is_Initialized return Boolean is (Database.Is_Initialized);

   function Session return Session_Type is
   begin
      if not Database.Is_Initialized or else Owner /= Current_Task then
         raise State_Error with "IMO application is not initialized on this task";
      end if;
      return Current;
   end Session;

   function Is_Current (Id : Session_Type) return Boolean is
     (Database.Is_Initialized and then Owner = Current_Task
      and then Id /= No_Session and then Id = Current);

   procedure Require_Session (Id : Session_Type) is
   begin
      if Id /= Session then
         raise State_Error with "Stale application reference";
      end if;
   end Require_Session;

   procedure Initialize (Location : String; Use_Default : Boolean) is
      Next : constant Session_Type := Current + 1;
   begin
      if Is_Initialized then
         raise State_Error with "IMO is already initialized";
      end if;
      if Use_Default then
         Database.Initialize;
      else
         Database.Initialize (Location);
      end if;
      Current := Next;
      Owner := Current_Task;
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
         Database.Shutdown;
         Owner := Null_Task_Id;
      end if;
   end Shutdown;

   procedure Validate_Name (Name : Unbounded_String) is
   begin
      if Ada.Strings.Fixed.Trim (To_String (Name), Ada.Strings.Both) = "" then
         raise Data_Error with "Name must not be empty";
      end if;
   end Validate_Name;
end IMO.Core;
