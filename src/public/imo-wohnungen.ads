with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Types;
with IMO.Haeuser;

package IMO.Wohnungen is
   use Ada.Strings.Unbounded;

   subtype Wohnung_Id_Type is Types.Id_Type;
   subtype Flaeche_Type is Types.Flaeche_Type;

   type Wohnung_Record_Type is tagged record
      Id      : Wohnung_Id_Type := Types.No_Id;
      Haus_Id : Haeuser.Haus_Id_Type := Types.No_Id;
      Name    : Unbounded_String;
      Flaeche : Flaeche_Type := 0.0;
   end record;

   function Get_Id      (Item : Wohnung_Record_Type) return Wohnung_Id_Type;
   function Get_Haus_Id (Item : Wohnung_Record_Type) return Haeuser.Haus_Id_Type;
   function Get_Name    (Item : Wohnung_Record_Type) return String;
   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type;

   type Wohnung_Type is tagged limited private;

   procedure Create (Item : in out Wohnung_Type; Haus : Haeuser.Haus_Type);
   procedure Open   (Item : in out Wohnung_Type; Id : Wohnung_Id_Type);
   procedure Save   (Item : in out Wohnung_Type);
   procedure Delete (Item : in out Wohnung_Type);

   function Get_Id      (Item : Wohnung_Type) return Wohnung_Id_Type;
   function Get_Haus_Id (Item : Wohnung_Type) return Haeuser.Haus_Id_Type;
   function Get_Name    (Item : Wohnung_Type) return String;
   function Get_Flaeche (Item : Wohnung_Type) return Flaeche_Type;

   procedure Set_Name    (Item : in out Wohnung_Type; Value : String);
   procedure Set_Flaeche (Item : in out Wohnung_Type; Value : Flaeche_Type);

   package Wohnung_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Wohnung_Record_Type);

   type Wohnung_List_Type is new Wohnung_Vectors.Vector with null record;

   procedure Load (Item : in out Wohnung_List_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Record_Type);
   function Count (Item : Wohnung_List_Type) return Natural;

private
   type Wohnung_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Wohnung_Record_Type;
   end record;
end IMO.Wohnungen;
