with IMO.Model.Properties; use IMO.Model.Properties;

package IMO.Properties is
   subtype Property_Id_Type is Model.Properties.Property_Id_Type;

   subtype Property_Record_Type is Model.Properties.Property_Record_Type;

   function Get_Id   (Item : Property_Record_Type) return Property_Id_Type
     renames Model.Properties.Get_Id;
   function Get_Name (Item : Property_Record_Type) return String
     renames Model.Properties.Get_Name;

   function "=" (Left, Right : Property_Record_Type) return Boolean
     renames Model.Properties."=";

   type Property_Type is tagged limited private;

   procedure Create (Item : in out Property_Type);
   procedure Open   (Item : in out Property_Type; Id : Property_Id_Type);
   procedure Save   (Item : in out Property_Type);
   procedure Delete (Item : in out Property_Type);

   function Get_Id   (Item : Property_Type) return Property_Id_Type;
   function Get_Name (Item : Property_Type) return String;

   procedure Set_Name (Item : in out Property_Type; Value : String);

   package Property_Vectors renames Model.Properties.Property_Vectors;

   type Property_List_Type is new Property_Vectors.Vector with null record;

   procedure Load (Item : in out Property_List_Type);
   function Count (Item : Property_List_Type) return Natural;

private
   type Property_Type is tagged limited record
      State   : State_Type := Unbound;
      Session : Session_Type := No_Session;
      Data    : Property_Record_Type;
   end record;
end IMO.Properties;
