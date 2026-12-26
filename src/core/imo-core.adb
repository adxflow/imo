with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Task_Identification; use Ada.Task_Identification;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Haeuser; use IMO.Model.Haeuser;
with IMO.Model.Wohnungen; use IMO.Model.Wohnungen;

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
         Driver.all.Reset;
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

   procedure Save_Haus (Item : in out Haus_Record_Type) is
   begin
      Validate_Name (Item.Name);
      Driver.all.Save_Haus (Item);
   end Save_Haus;

   function Get_Haus (Id : Id_Type) return Haus_Record_Type is
     (Driver.all.Get_Haus (Id));

   procedure Require_Haus (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Haus must be saved first";
      end if;
      if Get_Haus (Id).Id /= Id then
         raise Data_Error with "Invalid Haus identity";
      end if;
   end Require_Haus;

   procedure Delete_Haus (Id : Id_Type) is
   begin
      if not Wohnung_Vectors.Is_Empty (Get_Wohnung_List_From_Haus_Id (Id)) then
         raise Data_Error with "Haus still contains Wohnungen";
      end if;
      Driver.all.Delete_Haus (Id);
   end Delete_Haus;

   function Get_Haus_List return Haus_Vectors.Vector is (Driver.all.Get_Haus_List);

   procedure Save_Wohnung (Item : in out Wohnung_Record_Type) is
   begin
      Require_Haus (Item.Haus_Id);
      Validate_Name (Item.Name);
      if Item.Flaeche <= 0.0 then
         raise Data_Error with "Wohnung area must be positive";
      end if;
      if Item.Id /= No_Id and then Get_Wohnung (Item.Id).Haus_Id /= Item.Haus_Id then
         raise Data_Error with "Wohnung cannot be moved to another Haus";
      end if;
      Driver.all.Save_Wohnung (Item);
   end Save_Wohnung;

   function Get_Wohnung (Id : Id_Type) return Wohnung_Record_Type is
     (Driver.all.Get_Wohnung (Id));

   procedure Delete_Wohnung (Id : Id_Type) is
   begin
      Driver.all.Delete_Wohnung (Id);
   end Delete_Wohnung;

   function Get_Wohnung_List return Wohnung_Vectors.Vector is
     (Driver.all.Get_Wohnung_List);

   function Get_Wohnung_List_From_Haus_Id
     (Haus_Id : Id_Type) return Wohnung_Vectors.Vector
   is
      Result : Wohnung_Vectors.Vector;
   begin
      Require_Haus (Haus_Id);
      for Wohnung of Get_Wohnung_List loop
         if Wohnung.Haus_Id = Haus_Id then
            Result.Append (Wohnung);
         end if;
      end loop;
      return Result;
   end Get_Wohnung_List_From_Haus_Id;
end IMO.Core;
