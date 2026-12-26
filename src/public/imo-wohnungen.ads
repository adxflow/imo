with IMO.Model.Wohnungen; use IMO.Model.Wohnungen;
with IMO.Haeuser; use IMO.Haeuser;

package IMO.Wohnungen is
   subtype Wohnung_Id_Type is Model.Wohnungen.Wohnung_Id_Type;
   subtype Flaeche_Type is Model.Wohnungen.Flaeche_Type;

   subtype Wohnung_Record_Type is Model.Wohnungen.Wohnung_Record_Type;

   function Get_Id      (Item : Wohnung_Record_Type) return Wohnung_Id_Type
     renames Model.Wohnungen.Get_Id;
   function Get_Haus_Id (Item : Wohnung_Record_Type) return Haus_Id_Type
     renames Model.Wohnungen.Get_Haus_Id;
   function Get_Name    (Item : Wohnung_Record_Type) return String
     renames Model.Wohnungen.Get_Name;
   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type
     renames Model.Wohnungen.Get_Flaeche;

   function "=" (Left, Right : Wohnung_Record_Type) return Boolean
     renames Model.Wohnungen."=";

   type Wohnung_Type is tagged limited private;

   procedure Create (Item : in out Wohnung_Type; Haus : Haus_Type);
   procedure Open   (Item : in out Wohnung_Type; Id : Wohnung_Id_Type);
   procedure Save   (Item : in out Wohnung_Type);
   procedure Delete (Item : in out Wohnung_Type);

   function Get_Id      (Item : Wohnung_Type) return Wohnung_Id_Type;
   function Get_Haus_Id (Item : Wohnung_Type) return Haus_Id_Type;
   function Get_Name    (Item : Wohnung_Type) return String;
   function Get_Flaeche (Item : Wohnung_Type) return Flaeche_Type;

   procedure Set_Name    (Item : in out Wohnung_Type; Value : String);
   procedure Set_Flaeche (Item : in out Wohnung_Type; Value : Flaeche_Type);

   package Wohnung_Vectors renames Model.Wohnungen.Wohnung_Vectors;

   type Wohnung_List_Type is new Wohnung_Vectors.Vector with null record;

   procedure Load (Item : in out Wohnung_List_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haus_Type);
   procedure Load (Item : in out Wohnung_List_Type; Haus : Haus_Record_Type);
   function Count (Item : Wohnung_List_Type) return Natural;

private
   type Wohnung_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Wohnung_Record_Type;
   end record;
end IMO.Wohnungen;
