with IMO.Types; use IMO.Types;
with IMO.Model.Billing; use IMO.Model.Billing;
with IMO.Leases; use IMO.Leases;

package IMO.Billing is
   subtype Billing_Record_Type is Model.Billing.Billing_Record_Type;

   function "=" (Left, Right : Billing_Record_Type) return Boolean
     renames Model.Billing."=";

   type Billing_Type is new Object_Type with private;

   procedure Create (Item : in out Billing_Type; Lease : Lease_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Lease_Id         (Item : Billing_Type) return Id_Type;
   function Get_Start_Date       (Item : Billing_Type) return Time_Type;
   function Get_End_Date         (Item : Billing_Type) return Time_Type;
   function Get_Costs            (Item : Billing_Type) return Amount_Type;
   function Get_Prepayments      (Item : Billing_Type) return Amount_Type;
   function Get_Info             (Item : Billing_Type) return String;

   procedure Set_Start_Date       (Item : in out Billing_Type; Value : Time_Type);
   procedure Set_End_Date         (Item : in out Billing_Type; Value : Time_Type);
   procedure Set_Costs            (Item : in out Billing_Type; Value : Amount_Type);
   procedure Set_Prepayments      (Item : in out Billing_Type; Value : Amount_Type);
   procedure Set_Info             (Item : in out Billing_Type; Value : String);

   function Get_Balance (Item : Billing_Record_Type) return Amount_Type;
   function Get_Balance (Item : Billing_Type) return Amount_Type;

   package Billing_Vectors renames Model.Billing.Billing_Vectors;

   type Billing_List_Type is new Billing_Vectors.Vector with null record;

   procedure Load (Item : in out Billing_List_Type);
   procedure Load (Item : in out Billing_List_Type; Lease : Lease_Type);
   procedure Load (Item : in out Billing_List_Type; Lease : Lease_Record_Type);
   function Count (Item : Billing_List_Type) return Natural;

private
   type Billing_Type is new Object_Type with record
      Data : Billing_Record_Type;
   end record;

   overriding function Stored_Id (Item : Billing_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Billing_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Billing_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Billing_Type; Key : Lifecycle_Key);
end IMO.Billing;
