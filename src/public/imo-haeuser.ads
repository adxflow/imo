with Ada.Iterator_Interfaces;
with IMO.Types;
private with IMO.Core;

package IMO.Haeuser is
   subtype Haus_Id_Type is Types.Haus_Id_Type;

   type Haus_Type is tagged limited private;

   procedure Create (Item : in out Haus_Type);
   procedure Open (Item : in out Haus_Type; Id : Haus_Id_Type);
   procedure Save (Item : in out Haus_Type);
   procedure Delete (Item : in out Haus_Type);

   function Get_Id      (Item : Haus_Type) return Haus_Id_Type;
   function Get_Name    (Item : Haus_Type) return String;
   function Get_Strasse (Item : Haus_Type) return String;
   function Get_PLZ     (Item : Haus_Type) return String;
   function Get_Ort     (Item : Haus_Type) return String;

   procedure Set_Name    (Item : in out Haus_Type; Value : String);
   procedure Set_Strasse (Item : in out Haus_Type; Value : String);
   procedure Set_PLZ     (Item : in out Haus_Type; Value : String);
   procedure Set_Ort     (Item : in out Haus_Type; Value : String);

   -- A read-only value snapshot of a saved Haus.
   type Haus_View_Type is tagged private;
   function Get_Id      (Item : Haus_View_Type) return Haus_Id_Type;
   function Get_Name    (Item : Haus_View_Type) return String;
   function Get_Strasse (Item : Haus_View_Type) return String;
   function Get_PLZ     (Item : Haus_View_Type) return String;
   function Get_Ort     (Item : Haus_View_Type) return String;

   -- Ada iteration protocol; ordinary clients use "for Haus of Haus_List".
   type Cursor is private;
   function Has_Element (Position : Cursor) return Boolean;
   package Iterators is new Ada.Iterator_Interfaces (Cursor, Has_Element);

   type Haus_List_Type is tagged limited private
     with Constant_Indexing => Element,
          Default_Iterator  => Iterate,
          Iterator_Element  => Haus_View_Type;

   procedure Load (Item : in out Haus_List_Type);
   procedure Clear (Item : in out Haus_List_Type);
   function Count (Item : Haus_List_Type) return Natural;
   function Is_Empty (Item : Haus_List_Type) return Boolean;

   function Iterate
     (Item : Haus_List_Type) return Iterators.Forward_Iterator'Class;
   function Element
     (Item : Haus_List_Type'Class; Position : Cursor) return Haus_View_Type;

private
   type State_Type is (Unbound, New_Object, Existing);

   type Haus_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Core.Session_Type := Core.No_Session;
      Data    : Core.Haus_Data_Type;
   end record;

   type Haus_View_Type is tagged record
      Session : Core.Session_Type := Core.No_Session;
      Data    : Core.Haus_Data_Type;
   end record;

   type Cursor is record
      Index    : Natural := 0;
      Revision : Core.Revision_Type := 0;
   end record;

   type Haus_List_Type is tagged limited record
      Session  : Core.Session_Type := Core.No_Session;
      Revision : Core.Revision_Type := 0;
      Data     : Core.Haus_Vectors.Vector;
   end record;
end IMO.Haeuser;
