with IMO.Model.Units; use IMO.Model.Units;
with IMO.Buildings; use IMO.Buildings;

package IMO.Units is
   subtype Unit_Id_Type is Model.Units.Unit_Id_Type;
   subtype Area_Type is Model.Units.Area_Type;

   subtype Unit_Record_Type is Model.Units.Unit_Record_Type;

   function Get_Id          (Item : Unit_Record_Type) return Unit_Id_Type
     renames Model.Units.Get_Id;
   function Get_Building_Id (Item : Unit_Record_Type) return Building_Id_Type
     renames Model.Units.Get_Building_Id;
   function Get_Name        (Item : Unit_Record_Type) return String
     renames Model.Units.Get_Name;
   function Get_Area        (Item : Unit_Record_Type) return Area_Type
     renames Model.Units.Get_Area;
   function Get_Floor       (Item : Unit_Record_Type) return Integer
     renames Model.Units.Get_Floor;

   function "=" (Left, Right : Unit_Record_Type) return Boolean
     renames Model.Units."=";

   type Unit_Type is tagged limited private;

   procedure Create (Item : in out Unit_Type; Building : Building_Type);
   procedure Open   (Item : in out Unit_Type; Id : Unit_Id_Type);
   procedure Save   (Item : in out Unit_Type);
   procedure Delete (Item : in out Unit_Type);

   function Get_Id          (Item : Unit_Type) return Unit_Id_Type;
   function Get_Building_Id (Item : Unit_Type) return Building_Id_Type;
   function Get_Name        (Item : Unit_Type) return String;
   function Get_Area        (Item : Unit_Type) return Area_Type;
   function Get_Floor       (Item : Unit_Type) return Integer;

   procedure Set_Name        (Item : in out Unit_Type; Value : String);
   procedure Set_Area        (Item : in out Unit_Type; Value : Area_Type);
   procedure Set_Floor       (Item : in out Unit_Type; Value : Integer);

   package Unit_Vectors renames Model.Units.Unit_Vectors;

   type Unit_List_Type is new Unit_Vectors.Vector with null record;

   procedure Load (Item : in out Unit_List_Type);
   procedure Load (Item : in out Unit_List_Type; Building : Building_Type);
   procedure Load (Item : in out Unit_List_Type; Building : Building_Record_Type);
   function Count (Item : Unit_List_Type) return Natural;

private
   type Unit_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Unit_Record_Type;
   end record;
end IMO.Units;
