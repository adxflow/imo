with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Types;

package IMO.Haeuser is
   use Ada.Strings.Unbounded;

   subtype Haus_Id_Type is Types.Id_Type;

   type Haus_Record_Type is tagged record
      Id      : Haus_Id_Type := Types.No_Id;
      Name    : Unbounded_String;
      Strasse : Unbounded_String;
      PLZ     : Unbounded_String;
      Ort     : Unbounded_String;
   end record;

   function Get_Id      (Item : Haus_Record_Type) return Haus_Id_Type;
   function Get_Name    (Item : Haus_Record_Type) return String;
   function Get_Strasse (Item : Haus_Record_Type) return String;
   function Get_PLZ     (Item : Haus_Record_Type) return String;
   function Get_Ort     (Item : Haus_Record_Type) return String;

   type Haus_Type is tagged limited private;

   procedure Create (Item : in out Haus_Type);
   procedure Open   (Item : in out Haus_Type; Id : Haus_Id_Type);
   procedure Save   (Item : in out Haus_Type);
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

   package Haus_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Haus_Record_Type);

   type Haus_List_Type is new Haus_Vectors.Vector with null record;

   procedure Load (Item : in out Haus_List_Type);
   function Count (Item : Haus_List_Type) return Natural;

private
   type Haus_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Haus_Record_Type;
   end record;
end IMO.Haeuser;
