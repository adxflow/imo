with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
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

   procedure Save_Property (Item : in out Property_Record_Type) is
   begin
      Validate_Name (Item.Name);
      Driver.all.Save_Property (Item);
   end Save_Property;

   function Get_Property (Id : Id_Type) return Property_Record_Type is
     (Driver.all.Get_Property (Id));

   procedure Require_Property (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Property must be saved first";
      end if;
      if Get_Property (Id).Id /= Id then
         raise Data_Error with "Invalid Property identity";
      end if;
   end Require_Property;

   procedure Delete_Property (Id : Id_Type) is
   begin
      if not Building_Vectors.Is_Empty (Get_Building_List_From_Property_Id (Id)) then
         raise Data_Error with "Property still contains Buildings";
      end if;
      Driver.all.Delete_Property (Id);
   end Delete_Property;

   function Get_Property_List return Property_Vectors.Vector is (Driver.all.Get_Property_List);

   procedure Save_Building (Item : in out Building_Record_Type) is
   begin
      Require_Property (Item.Property_Id);
      Validate_Name (Item.Name);
      if Item.Id /= No_Id and then Get_Building (Item.Id).Property_Id /= Item.Property_Id then
         raise Data_Error with "Building cannot be moved to another Property";
      end if;
      Driver.all.Save_Building (Item);
   end Save_Building;

   function Get_Building (Id : Id_Type) return Building_Record_Type is
     (Driver.all.Get_Building (Id));

   procedure Require_Building (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Building must be saved first";
      end if;
      if Get_Building (Id).Id /= Id then
         raise Data_Error with "Invalid Building identity";
      end if;
   end Require_Building;

   procedure Delete_Building (Id : Id_Type) is
   begin
      if not Unit_Vectors.Is_Empty (Get_Unit_List_From_Building_Id (Id)) then
         raise Data_Error with "Building still contains Units";
      end if;
      Driver.all.Delete_Building (Id);
   end Delete_Building;

   function Get_Building_List return Building_Vectors.Vector is (Driver.all.Get_Building_List);

   procedure Save_Unit (Item : in out Unit_Record_Type) is
   begin
      Require_Building (Item.Building_Id);
      Validate_Name (Item.Name);
      if Item.Area <= 0.0 then
         raise Data_Error with "Unit area must be positive";
      end if;
      if Item.Id /= No_Id and then Get_Unit (Item.Id).Building_Id /= Item.Building_Id then
         raise Data_Error with "Unit cannot be moved to another Building";
      end if;
      Driver.all.Save_Unit (Item);
   end Save_Unit;

   function Get_Unit (Id : Id_Type) return Unit_Record_Type is
     (Driver.all.Get_Unit (Id));

   procedure Delete_Unit (Id : Id_Type) is
   begin
      Driver.all.Delete_Unit (Id);
   end Delete_Unit;

   function Get_Unit_List return Unit_Vectors.Vector is
     (Driver.all.Get_Unit_List);

   function Get_Building_List_From_Property_Id
     (Property_Id : Id_Type) return Building_Vectors.Vector
   is
      Result : Building_Vectors.Vector;
   begin
      Require_Property (Property_Id);
      for Building of Get_Building_List loop
         if Building.Property_Id = Property_Id then
            Result.Append (Building);
         end if;
      end loop;
      return Result;
   end Get_Building_List_From_Property_Id;

   function Get_Unit_List_From_Building_Id
     (Building_Id : Id_Type) return Unit_Vectors.Vector
   is
      Result : Unit_Vectors.Vector;
   begin
      Require_Building (Building_Id);
      for Unit of Get_Unit_List loop
         if Unit.Building_Id = Building_Id then
            Result.Append (Unit);
         end if;
      end loop;
      return Result;
   end Get_Unit_List_From_Building_Id;
end IMO.Core;
