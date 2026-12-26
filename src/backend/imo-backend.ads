with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Types;

private package IMO.Backend is
   use IMO.Types;
   use Ada.Strings.Unbounded;

   type Haus_Data_Type is record
      Id      : Id_Type := No_Id;
      Name    : Unbounded_String;
      Strasse : Unbounded_String;
      PLZ     : Unbounded_String;
      Ort     : Unbounded_String;
   end record;

   package Haus_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Haus_Data_Type);

   type Wohnung_Data_Type is record
      Id      : Id_Type := No_Id;
      Haus_Id : Id_Type := No_Id;
      Name    : Unbounded_String;
      Flaeche : Flaeche_Type := 0.0;
   end record;

   package Wohnung_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Wohnung_Data_Type);

   type Backend_Type is limited interface;
   type Backend_Access is access all Backend_Type'Class;

   procedure Reset (Store : in out Backend_Type) is abstract;
   procedure Insert_Haus
     (Store : in out Backend_Type; Item : in out Haus_Data_Type) is abstract;
   procedure Update_Haus
     (Store : in out Backend_Type; Item : Haus_Data_Type) is abstract;
   function Get_Haus
     (Store : Backend_Type; Id : Id_Type) return Haus_Data_Type is abstract;
   procedure Delete_Haus
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Haeuser (Store : Backend_Type) return Haus_Vectors.Vector is abstract;
   procedure Insert_Wohnung
     (Store : in out Backend_Type; Item : in out Wohnung_Data_Type) is abstract;
   procedure Update_Wohnung
     (Store : in out Backend_Type; Item : Wohnung_Data_Type) is abstract;
   function Get_Wohnung
     (Store : Backend_Type; Id : Id_Type) return Wohnung_Data_Type is abstract;
   procedure Delete_Wohnung
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   -- No_Id means all apartments; otherwise filter by Haus_Id.
   function Get_Wohnungen
     (Store : Backend_Type; Haus_Id : Id_Type) return Wohnung_Vectors.Vector is abstract;
end IMO.Backend;
