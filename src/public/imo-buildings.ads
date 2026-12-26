with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Properties; use IMO.Properties;

package IMO.Buildings is
   subtype Building_Id_Type is Model.Buildings.Building_Id_Type;

   subtype Building_Record_Type is Model.Buildings.Building_Record_Type;

   function Get_Id          (Item : Building_Record_Type) return Building_Id_Type
     renames Model.Buildings.Get_Id;
   function Get_Property_Id (Item : Building_Record_Type) return Property_Id_Type
     renames Model.Buildings.Get_Property_Id;
   function Get_Name        (Item : Building_Record_Type) return String
     renames Model.Buildings.Get_Name;
   function Get_Street      (Item : Building_Record_Type) return String
     renames Model.Buildings.Get_Street;
   function Get_Postal_Code (Item : Building_Record_Type) return String
     renames Model.Buildings.Get_Postal_Code;
   function Get_City        (Item : Building_Record_Type) return String
     renames Model.Buildings.Get_City;

   function "=" (Left, Right : Building_Record_Type) return Boolean
     renames Model.Buildings."=";

   type Building_Type is tagged limited private;

   procedure Create (Item : in out Building_Type; Property : Property_Type);
   procedure Open   (Item : in out Building_Type; Id : Building_Id_Type);
   procedure Save   (Item : in out Building_Type);
   procedure Delete (Item : in out Building_Type);

   function Get_Id          (Item : Building_Type) return Building_Id_Type;
   function Get_Property_Id (Item : Building_Type) return Property_Id_Type;
   function Get_Name        (Item : Building_Type) return String;
   function Get_Street      (Item : Building_Type) return String;
   function Get_Postal_Code (Item : Building_Type) return String;
   function Get_City        (Item : Building_Type) return String;

   procedure Set_Name        (Item : in out Building_Type; Value : String);
   procedure Set_Street      (Item : in out Building_Type; Value : String);
   procedure Set_Postal_Code (Item : in out Building_Type; Value : String);
   procedure Set_City        (Item : in out Building_Type; Value : String);

   package Building_Vectors renames Model.Buildings.Building_Vectors;

   type Building_List_Type is new Building_Vectors.Vector with null record;

   procedure Load (Item : in out Building_List_Type);
   procedure Load (Item : in out Building_List_Type; Property : Property_Type);
   procedure Load (Item : in out Building_List_Type; Property : Property_Record_Type);
   function Count (Item : Building_List_Type) return Natural;

private
   type Building_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Building_Record_Type;
   end record;
end IMO.Buildings;
