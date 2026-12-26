with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Types;

private package IMO.Backend is
   use IMO.Types;
   use Ada.Strings.Unbounded;

   type Haus_Data_Type is record
      Id      : Haus_Id_Type := No_Haus;
      Name    : Unbounded_String;
      Strasse : Unbounded_String;
      PLZ     : Unbounded_String;
      Ort     : Unbounded_String;
   end record;

   package Haus_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Haus_Data_Type);

   type Backend_Type is limited interface;
   type Backend_Access is access all Backend_Type'Class;

   procedure Reset (Store : in out Backend_Type) is abstract;
   procedure Insert_Haus
     (Store : in out Backend_Type; Item : in out Haus_Data_Type) is abstract;
   procedure Update_Haus
     (Store : in out Backend_Type; Item : Haus_Data_Type) is abstract;
   function Get_Haus
     (Store : Backend_Type; Id : Haus_Id_Type) return Haus_Data_Type is abstract;
   procedure Delete_Haus
     (Store : in out Backend_Type; Id : Haus_Id_Type) is abstract;
   function Get_Haeuser (Store : Backend_Type) return Haus_Vectors.Vector is abstract;
end IMO.Backend;
