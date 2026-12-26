with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core;
with IMO.Haeuser;

package body IMO.Wohnungen is
   use type Core.Session_Type;
   use type Core.Revision_Type;

   procedure Require_Bound (Item : Wohnung_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Wohnung is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Wohnung_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Wohnung is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Wohnung_Type; Haus : Haeuser.Haus_Type) is
      Session : constant Core.Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Haus_Id : constant Haeuser.Haus_Id_Type := Haus.Get_Id;
      begin
         Core.Require_Haus (Haus_Id);
         Item.Data := (Haus_Id => Haus_Id, others => <>);
      end;
      Item.Session := Session;
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Wohnung_Type; Id : Wohnung_Id_Type) is
      Session : constant Core.Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Get_Wohnung (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Wohnung_Type) is
   begin
      Require_Bound (Item);
      case Item.State is
         when New_Object =>
            Core.Insert_Wohnung (Item.Data);
            Item.State := Existing;
         when Existing =>
            Core.Update_Wohnung (Item.Data);
         when Unbound =>
            raise State_Error;
      end case;
   end Save;

   procedure Delete (Item : in out Wohnung_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Wohnung can be deleted";
      end if;
      Core.Delete_Wohnung (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := Core.No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Wohnung_Type) return Wohnung_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Wohnung_Type) return String is
   begin
      Require_Bound (Item);
      return To_String (Item.Data.Name);
   end Get_Name;

   function Get_Haus_Id (Item : Wohnung_Type) return Haeuser.Haus_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Haus_Id;
   end Get_Haus_Id;

   function Get_Flaeche (Item : Wohnung_Type) return Flaeche_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Flaeche;
   end Get_Flaeche;

   procedure Set_Name (Item : in out Wohnung_Type; Value : String) is
   begin
      Require_Bound (Item);
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Flaeche (Item : in out Wohnung_Type; Value : Flaeche_Type) is
   begin
      Require_Bound (Item);
      Item.Data.Flaeche := Value;
   end Set_Flaeche;

   function Get_Id (Item : Wohnung_Record_Type) return Wohnung_Id_Type is
   begin
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Wohnung_Record_Type) return String is
   begin
      return To_String (Item.Data.Name);
   end Get_Name;

   function Get_Haus_Id (Item : Wohnung_Record_Type) return Haeuser.Haus_Id_Type is
   begin
      return Item.Data.Haus_Id;
   end Get_Haus_Id;

   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type is
   begin
      return Item.Data.Flaeche;
   end Get_Flaeche;

   procedure Check_List (Item : Wohnung_List_Type'Class) is
   begin
      if Item.Session /= Core.No_Session then
         Core.Require_Session (Item.Session);
      end if;
   end Check_List;

   procedure Load (Item : in out Wohnung_List_Type) is
      Session : constant Core.Session_Type := Core.Session;
      Data    : Core.Wohnung_Vectors.Vector := Core.Get_Wohnungen;
      Revision : constant Core.Revision_Type := Core.Next_Revision;
   begin
      Item.Data.Move (Data);
      Item.Session := Session;
      Item.Revision := Revision;
   end Load;

   procedure Load_For_Haus
     (Item : in out Wohnung_List_Type; Haus_Id : Haeuser.Haus_Id_Type)
   is
      Session  : constant Core.Session_Type := Core.Session;
      Data     : Core.Wohnung_Vectors.Vector := Core.Get_Wohnungen (Haus_Id);
      Revision : constant Core.Revision_Type := Core.Next_Revision;
   begin
      Item.Data.Move (Data);
      Item.Session := Session;
      Item.Revision := Revision;
   end Load_For_Haus;

   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Type) is
   begin
      Load_For_Haus (Item, Haus.Get_Id);
   end Load;

   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Record_Type) is
   begin
      Load_For_Haus (Item, Haus.Get_Id);
   end Load;

   procedure Clear (Item : in out Wohnung_List_Type) is
   begin
      Item.Data.Clear;
      Item.Session := Core.No_Session;
      Item.Revision := 0;
   end Clear;

   function Count (Item : Wohnung_List_Type) return Natural is
   begin
      Check_List (Item);
      return Natural (Item.Data.Length);
   end Count;

   function Is_Empty (Item : Wohnung_List_Type) return Boolean is (Item.Count = 0);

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
     (Item : Wohnung_List_Type) return Iterators.Forward_Iterator'Class is
   begin
      Check_List (Item);
      return Result : List_Iterator do
         Result.Length := Item.Count;
         Result.Revision := Item.Revision;
         Result.Session := Item.Session;
      end return;
   end Iterate;

   function Element
     (Item : Wohnung_List_Type'Class; Position : Cursor) return Wohnung_Record_Type is
   begin
      Check_List (Item);
      if Position.Revision /= Item.Revision or else not Has_Element (Position)
        or else Position.Index > Natural (Item.Data.Length)
      then
         raise State_Error with "Invalid or stale Wohnung list cursor";
      end if;
      return (Data => Item.Data.Element (Position.Index));
   end Element;
end IMO.Wohnungen;
