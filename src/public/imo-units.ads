with IMO.Types; use IMO.Types;
with IMO.Model.Units; use IMO.Model.Units;
with IMO.Buildings; use IMO.Buildings;

package IMO.Units is
   subtype Area_Type is Model.Units.Area_Type;

   subtype Unit_Record_Type is Model.Units.Unit_Record_Type;

   function "=" (Left, Right : Unit_Record_Type) return Boolean
     renames Model.Units."=";

   type Unit_Type is new Object_Type with private;

   procedure Create (Item : in out Unit_Type; Building : Building_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Building_Id (Item : Unit_Type) return Id_Type;
   function Get_Name        (Item : Unit_Type) return String;
   function Get_Area        (Item : Unit_Type) return Area_Type;
   function Get_Floor       (Item : Unit_Type) return Integer;
   function Get_Info        (Item : Unit_Type) return String;

   procedure Set_Name        (Item : in out Unit_Type; Value : String);
   procedure Set_Area        (Item : in out Unit_Type; Value : Area_Type);
   procedure Set_Floor       (Item : in out Unit_Type; Value : Integer);
   procedure Set_Info        (Item : in out Unit_Type; Value : String);

   package Unit_Vectors renames Model.Units.Unit_Vectors;

   type Unit_List_Type is new Unit_Vectors.Vector with null record;

   procedure Load (Item : in out Unit_List_Type);
   procedure Load (Item : in out Unit_List_Type; Building : Building_Type);
   procedure Load (Item : in out Unit_List_Type; Building : Building_Record_Type);
   function Count (Item : Unit_List_Type) return Natural;

private
   type Unit_Type is new Object_Type with record
      Data : Unit_Record_Type;
   end record;

   overriding function Stored_Id (Item : Unit_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Unit_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Unit_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Unit_Type; Key : Lifecycle_Key);
end IMO.Units;
