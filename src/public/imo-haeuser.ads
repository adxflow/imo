with IMO.Model.Haeuser; use IMO.Model.Haeuser;

package IMO.Haeuser is
   subtype Haus_Id_Type is Model.Haeuser.Haus_Id_Type;

   subtype Haus_Record_Type is Model.Haeuser.Haus_Record_Type;

   function Get_Id      (Item : Haus_Record_Type) return Haus_Id_Type
     renames Model.Haeuser.Get_Id;
   function Get_Name    (Item : Haus_Record_Type) return String
     renames Model.Haeuser.Get_Name;
   function Get_Strasse (Item : Haus_Record_Type) return String
     renames Model.Haeuser.Get_Strasse;
   function Get_PLZ     (Item : Haus_Record_Type) return String
     renames Model.Haeuser.Get_PLZ;
   function Get_Ort     (Item : Haus_Record_Type) return String
     renames Model.Haeuser.Get_Ort;

   function "=" (Left, Right : Haus_Record_Type) return Boolean
     renames Model.Haeuser."=";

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

   package Haus_Vectors renames Model.Haeuser.Haus_Vectors;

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
