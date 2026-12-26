with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Task_Identification; use Ada.Task_Identification;
with IMO.Types; use IMO.Types;

package body IMO.Core is
   use type Backend.Backend_Access;

   Storage : Backend.Backend_Access := null;
   Owner   : Task_Id := Null_Task_Id;
   Current : Session_Type := No_Session;
   Revision : Revision_Type := 0;

   function Is_Initialized return Boolean is (Storage /= null);

   function Session return Session_Type is
   begin
      if Storage = null or else Owner /= Current_Task then
         raise State_Error with "IMO application is not initialized on this task";
      end if;
      return Current;
   end Session;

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
      if Storage = null then
         return;
      end if;
      Require_Session (Current);
      Storage.all.Reset;
      Storage := null;
      Owner := Null_Task_Id;
   end Shutdown;

   function Next_Revision return Revision_Type is
   begin
      Require_Session (Current);
      Revision := Revision + 1;
      return Revision;
   end Next_Revision;

   procedure Validate (Item : Haus_Data_Type) is
   begin
      if Ada.Strings.Fixed.Trim (To_String (Item.Name), Ada.Strings.Both) = "" then
         raise Data_Error with "Haus name must not be empty";
      end if;
   end Validate;

   procedure Insert_Haus (Item : in out Haus_Data_Type) is
   begin
      Require_Session (Current);
      Validate (Item);
      if Item.Id /= No_Haus then
         raise State_Error with "New Haus already has an identity";
      end if;
      Storage.all.Insert_Haus (Item);
   end Insert_Haus;

   procedure Update_Haus (Item : Haus_Data_Type) is
   begin
      Require_Session (Current);
      Validate (Item);
      if Item.Id = No_Haus then
         raise State_Error with "Haus has no identity";
      end if;
      Storage.all.Update_Haus (Item);
   end Update_Haus;

   function Get_Haus (Id : Haus_Id_Type) return Haus_Data_Type is
   begin
      Require_Session (Current);
      return Storage.all.Get_Haus (Id);
   end Get_Haus;

   procedure Delete_Haus (Id : Haus_Id_Type) is
   begin
      Require_Session (Current);
      Storage.all.Delete_Haus (Id);
   end Delete_Haus;

   function Get_Haeuser return Haus_Vectors.Vector is
   begin
      Require_Session (Current);
      return Storage.all.Get_Haeuser;
   end Get_Haeuser;
end IMO.Core;
