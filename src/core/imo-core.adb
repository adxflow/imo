with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Task_Identification; use Ada.Task_Identification;

package body IMO.Core is
   use type Backend.Backend_Access;

   Storage : Backend.Backend_Access := null;
   Owner   : Task_Id := Null_Task_Id;
   Current : Session_Type := No_Session;

   function Is_Initialized return Boolean is (Storage /= null);

   function Driver return not null Backend.Backend_Access is
   begin
      if Storage = null or else Owner /= Current_Task then
         raise State_Error with "IMO application is not initialized on this task";
      end if;
      return Storage;
   end Driver;

   function Session return Session_Type is
   begin
      if Storage = null or else Owner /= Current_Task then
         raise State_Error with "IMO application is not initialized on this task";
      end if;
      return Current;
   end Session;

   function Is_Current (Id : Session_Type) return Boolean is
     (Storage /= null and then Owner = Current_Task
      and then Id /= No_Session and then Id = Current);

   procedure Require_Session (Id : Session_Type) is
   begin
      if Id /= Session then
         raise State_Error with "Stale application reference";
      end if;
   end Require_Session;

   procedure Initialize (Store : not null Backend.Backend_Access) is
      Next : constant Session_Type := Current + 1;
   begin
      if Is_Initialized then
         raise State_Error with "IMO is already initialized";
      end if;
      Store.all.Reset;
      Current := Next;
      Owner := Current_Task;
      Storage := Store;
   end Initialize;

   procedure Shutdown is
   begin
      if Is_Initialized then
         Driver.all.Shutdown;
         Storage := null;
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
