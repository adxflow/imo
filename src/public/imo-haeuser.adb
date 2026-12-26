with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core;
with IMO.Types; use IMO.Types;

package body IMO.Haeuser is
   use type Core.Session_Type;
   use type Core.Revision_Type;

   procedure Require_Bound (Item : Haus_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Haus is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Haus_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Haus is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Haus_Type) is
      Session : constant Core.Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := (others => <>);
      Item.Session := Session;
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Haus_Type; Id : Haus_Id_Type) is
      Session : constant Core.Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Get_Haus (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Haus_Type) is
   begin
      Require_Bound (Item);
      case Item.State is
         when New_Object =>
            Core.Insert_Haus (Item.Data);
            Item.State := Existing;
         when Existing =>
            Core.Update_Haus (Item.Data);
         when Unbound =>
            raise State_Error;
      end case;
   end Save;

   procedure Delete (Item : in out Haus_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Haus can be deleted";
      end if;
      Core.Delete_Haus (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := Core.No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Haus_Type) return Haus_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Haus_Type) return String is
   begin
      Require_Bound (Item);
      return To_String (Item.Data.Name);
   end Get_Name;

   function Get_Strasse (Item : Haus_Type) return String is
   begin
      Require_Bound (Item);
      return To_String (Item.Data.Strasse);
   end Get_Strasse;

   function Get_PLZ (Item : Haus_Type) return String is
   begin
      Require_Bound (Item);
      return To_String (Item.Data.PLZ);
   end Get_PLZ;

   function Get_Ort (Item : Haus_Type) return String is
   begin
      Require_Bound (Item);
      return To_String (Item.Data.Ort);
   end Get_Ort;

   procedure Set_Name (Item : in out Haus_Type; Value : String) is
   begin
      Require_Bound (Item);
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Strasse (Item : in out Haus_Type; Value : String) is
   begin
      Require_Bound (Item);
      Item.Data.Strasse := To_Unbounded_String (Value);
   end Set_Strasse;

   procedure Set_PLZ (Item : in out Haus_Type; Value : String) is
   begin
      Require_Bound (Item);
      Item.Data.PLZ := To_Unbounded_String (Value);
   end Set_PLZ;

   procedure Set_Ort (Item : in out Haus_Type; Value : String) is
   begin
      Require_Bound (Item);
      Item.Data.Ort := To_Unbounded_String (Value);
   end Set_Ort;

   function Get_Id (Item : Haus_View_Type) return Haus_Id_Type is
   begin
      Core.Require_Session (Item.Session);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Haus_View_Type) return String is
   begin
      Core.Require_Session (Item.Session);
      return To_String (Item.Data.Name);
   end Get_Name;

   function Get_Strasse (Item : Haus_View_Type) return String is
   begin
      Core.Require_Session (Item.Session);
      return To_String (Item.Data.Strasse);
   end Get_Strasse;

   function Get_PLZ (Item : Haus_View_Type) return String is
   begin
      Core.Require_Session (Item.Session);
      return To_String (Item.Data.PLZ);
   end Get_PLZ;

   function Get_Ort (Item : Haus_View_Type) return String is
   begin
      Core.Require_Session (Item.Session);
      return To_String (Item.Data.Ort);
   end Get_Ort;

   procedure Check_List (Item : Haus_List_Type'Class) is
   begin
      if Item.Session /= Core.No_Session then
         Core.Require_Session (Item.Session);
      end if;
   end Check_List;

   procedure Load (Item : in out Haus_List_Type) is
      Session : constant Core.Session_Type := Core.Session;
      Data    : Core.Haus_Vectors.Vector := Core.Get_Haeuser;
      Revision : constant Core.Revision_Type := Core.Next_Revision;
   begin
      Item.Data.Move (Data);
      Item.Session := Session;
      Item.Revision := Revision;
   end Load;

   procedure Clear (Item : in out Haus_List_Type) is
   begin
      Item.Data.Clear;
      Item.Session := Core.No_Session;
      Item.Revision := 0;
   end Clear;

   function Count (Item : Haus_List_Type) return Natural is
   begin
      Check_List (Item);
      return Natural (Item.Data.Length);
   end Count;

   function Is_Empty (Item : Haus_List_Type) return Boolean is (Item.Count = 0);

   function Has_Element (Position : Cursor) return Boolean is (Position.Index /= 0);

   type List_Iterator is new Iterators.Forward_Iterator with record
      Length   : Natural;
      Revision : Core.Revision_Type;
      Session  : Core.Session_Type;
   end record;

   overriding function First (Object : List_Iterator) return Cursor;
   overriding function Next
     (Object : List_Iterator; Position : Cursor) return Cursor;

   overriding function First (Object : List_Iterator) return Cursor is
   begin
      if Object.Session /= Core.No_Session then
         Core.Require_Session (Object.Session);
      end if;
      if Object.Length = 0 then
         return (Index => 0, Revision => Object.Revision);
      end if;
      return (Index => 1, Revision => Object.Revision);
   end First;

   overriding function Next
     (Object : List_Iterator; Position : Cursor) return Cursor is
   begin
      if Object.Session /= Core.No_Session then
         Core.Require_Session (Object.Session);
      end if;
      if Position.Revision /= Object.Revision then
         raise State_Error with "Cursor belongs to another iteration";
      end if;
      if Position.Index = 0 or else Position.Index >= Object.Length then
         return (Index => 0, Revision => Object.Revision);
      end if;
      return (Index => Position.Index + 1, Revision => Object.Revision);
   end Next;

   function Iterate
     (Item : Haus_List_Type) return Iterators.Forward_Iterator'Class is
   begin
      Check_List (Item);
      return Result : List_Iterator do
         Result.Length := Item.Count;
         Result.Revision := Item.Revision;
         Result.Session := Item.Session;
      end return;
   end Iterate;

   function Element
     (Item : Haus_List_Type'Class; Position : Cursor) return Haus_View_Type is
   begin
      Check_List (Item);
      if Position.Revision /= Item.Revision or else not Has_Element (Position)
        or else Position.Index > Natural (Item.Data.Length)
      then
         raise State_Error with "Invalid or stale Haus list cursor";
      end if;
      return (Session => Item.Session, Data => Item.Data.Element (Position.Index));
   end Element;
end IMO.Haeuser;
