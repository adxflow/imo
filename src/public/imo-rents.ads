with IMO.Types; use IMO.Types;
with IMO.Model.Rents; use IMO.Model.Rents;
with IMO.Leases; use IMO.Leases;

package IMO.Rents is
   subtype Rent_Record_Type is Model.Rents.Rent_Record_Type;

   function "=" (Left, Right : Rent_Record_Type) return Boolean
     renames Model.Rents."=";

   type Rent_Type is new Object_Type with private;

   procedure Create (Item : in out Rent_Type; Lease : Lease_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Lease_Id         (Item : Rent_Type) return Id_Type;
   function Get_Month            (Item : Rent_Type) return Time_Type;
   function Get_Base_Rent        (Item : Rent_Type) return Amount_Type;
   function Get_Service_Charges  (Item : Rent_Type) return Amount_Type;
   function Get_Info             (Item : Rent_Type) return String;

   procedure Set_Month            (Item : in out Rent_Type; Value : Time_Type);
   procedure Set_Base_Rent        (Item : in out Rent_Type; Value : Amount_Type);
   procedure Set_Service_Charges  (Item : in out Rent_Type; Value : Amount_Type);
   procedure Set_Info             (Item : in out Rent_Type; Value : String);

   function Get_Total (Item : Rent_Record_Type) return Amount_Type;
   function Get_Total (Item : Rent_Type) return Amount_Type;

   package Rent_Vectors renames Model.Rents.Rent_Vectors;

   type Rent_List_Type is new Rent_Vectors.Vector with null record;

   procedure Load (Item : in out Rent_List_Type);
   procedure Load (Item : in out Rent_List_Type; Lease : Lease_Type);
   procedure Load (Item : in out Rent_List_Type; Lease : Lease_Record_Type);
   function Count (Item : Rent_List_Type) return Natural;

private
   type Rent_Type is new Object_Type with record
      Data : Rent_Record_Type;
   end record;

   overriding function Stored_Id (Item : Rent_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Rent_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Rent_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Rent_Type; Key : Lifecycle_Key);
end IMO.Rents;
