with IMO.Types; use IMO.Types;
with IMO.Model.Leases; use IMO.Model.Leases;
with IMO.Units; use IMO.Units;
with IMO.Tenants; use IMO.Tenants;

package IMO.Leases is
   subtype Lease_Record_Type is Model.Leases.Lease_Record_Type;

   function "=" (Left, Right : Lease_Record_Type) return Boolean
     renames Model.Leases."=";

   type Lease_Type is new Object_Type with private;

   procedure Create (Item : in out Lease_Type; Unit : Unit_Type; Tenant : Tenant_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Unit_Id          (Item : Lease_Type) return Id_Type;
   function Get_Tenant_Id        (Item : Lease_Type) return Id_Type;
   function Get_Start_Date       (Item : Lease_Type) return Time_Type;
   function Get_End_Date         (Item : Lease_Type) return Time_Type;
   function Get_Base_Rent        (Item : Lease_Type) return Amount_Type;
   function Get_Service_Charges  (Item : Lease_Type) return Amount_Type;
   function Get_Deposit          (Item : Lease_Type) return Amount_Type;
   function Get_Info             (Item : Lease_Type) return String;

   procedure Set_Start_Date       (Item : in out Lease_Type; Value : Time_Type);
   procedure Set_End_Date         (Item : in out Lease_Type; Value : Time_Type);
   procedure Set_Base_Rent        (Item : in out Lease_Type; Value : Amount_Type);
   procedure Set_Service_Charges  (Item : in out Lease_Type; Value : Amount_Type);
   procedure Set_Deposit          (Item : in out Lease_Type; Value : Amount_Type);
   procedure Set_Info             (Item : in out Lease_Type; Value : String);

   function Get_Rent_Total (Item : Lease_Type) return Amount_Type;

   function Get_Payment_Total (Item : Lease_Type) return Amount_Type;

   function Get_Balance (Item : Lease_Type) return Amount_Type;

   function Get_Deposit_Balance (Item : Lease_Type) return Amount_Type;

   package Lease_Vectors renames Model.Leases.Lease_Vectors;

   type Lease_List_Type is new Lease_Vectors.Vector with null record;

   procedure Load (Item : in out Lease_List_Type);
   procedure Load (Item : in out Lease_List_Type; Unit : Unit_Type);
   procedure Load (Item : in out Lease_List_Type; Unit : Unit_Record_Type);
   procedure Load (Item : in out Lease_List_Type; Tenant : Tenant_Type);
   procedure Load (Item : in out Lease_List_Type; Tenant : Tenant_Record_Type);
   function Count (Item : Lease_List_Type) return Natural;

private
   type Lease_Type is new Object_Type with record
      Data : Lease_Record_Type;
   end record;

   overriding function Stored_Id (Item : Lease_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Lease_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Lease_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Lease_Type; Key : Lifecycle_Key);
end IMO.Leases;
