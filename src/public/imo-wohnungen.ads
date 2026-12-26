with Ada.Iterator_Interfaces;
with IMO.Types;
with IMO.Haeuser;
private with IMO.Core;

package IMO.Wohnungen is
   subtype Wohnung_Id_Type is Types.Id_Type;
   subtype Flaeche_Type is Types.Flaeche_Type;

   type Wohnung_Type is tagged limited private;

   procedure Create (Item : in out Wohnung_Type; Haus : Haeuser.Haus_Type);
   procedure Open (Item : in out Wohnung_Type; Id : Wohnung_Id_Type);
   procedure Save (Item : in out Wohnung_Type);
   procedure Delete (Item : in out Wohnung_Type);

   function Get_Id      (Item : Wohnung_Type) return Wohnung_Id_Type;
   function Get_Name    (Item : Wohnung_Type) return String;
   function Get_Haus_Id (Item : Wohnung_Type) return Haeuser.Haus_Id_Type;
   function Get_Flaeche (Item : Wohnung_Type) return Flaeche_Type;

   procedure Set_Name    (Item : in out Wohnung_Type; Value : String);
   procedure Set_Flaeche (Item : in out Wohnung_Type; Value : Flaeche_Type);

   -- A read-only value snapshot, independent of application and list lifetime.
   type Wohnung_Record_Type is tagged private;
   function Get_Id      (Item : Wohnung_Record_Type) return Wohnung_Id_Type;
   function Get_Name    (Item : Wohnung_Record_Type) return String;
   function Get_Haus_Id (Item : Wohnung_Record_Type) return Haeuser.Haus_Id_Type;
   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type;

   -- Ada iteration protocol; ordinary clients use "for Wohnung of Wohnung_List".
   type Cursor is private;
   function Has_Element (Position : Cursor) return Boolean;
   package Iterators is new Ada.Iterator_Interfaces (Cursor, Has_Element);

   type Wohnung_List_Type is tagged limited private
     with Constant_Indexing => Element,
          Default_Iterator  => Iterate,
          Iterator_Element  => Wohnung_Record_Type;

   procedure Load (Item : in out Wohnung_List_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Record_Type);
   procedure Clear (Item : in out Wohnung_List_Type);
   function Count (Item : Wohnung_List_Type) return Natural;
   function Is_Empty (Item : Wohnung_List_Type) return Boolean;

   function Iterate
     (Item : Wohnung_List_Type) return Iterators.Forward_Iterator'Class;
   function Element
     (Item : Wohnung_List_Type'Class; Position : Cursor) return Wohnung_Record_Type;

private
   type State_Type is (Unbound, New_Object, Existing);

   type Wohnung_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Core.Session_Type := Core.No_Session;
      Data    : Core.Wohnung_Data_Type;
   end record;

   type Wohnung_Record_Type is tagged record
      Data : Core.Wohnung_Data_Type;
   end record;

   type Cursor is record
      Index    : Natural := 0;
      Revision : Core.Revision_Type := 0;
   end record;

   type Wohnung_List_Type is tagged limited record
      Session  : Core.Session_Type := Core.No_Session;
      Revision : Core.Revision_Type := 0;
      Data     : Core.Wohnung_Vectors.Vector;
   end record;
end IMO.Wohnungen;
