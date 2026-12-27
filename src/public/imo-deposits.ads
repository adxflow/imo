with IMO.Types; use IMO.Types;
with IMO.Model.Deposits; use IMO.Model.Deposits;
with IMO.Leases; use IMO.Leases;

package IMO.Deposits is
   subtype Deposit_Record_Type is Model.Deposits.Deposit_Record_Type;

   function "=" (Left, Right : Deposit_Record_Type) return Boolean
     renames Model.Deposits."=";

   type Deposit_Type is new Object_Type with private;

   procedure Create (Item : in out Deposit_Type; Lease : Lease_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Lease_Id         (Item : Deposit_Type) return Id_Type;
   function Get_Date             (Item : Deposit_Type) return Time_Type;
   function Get_Amount           (Item : Deposit_Type) return Amount_Type;
   function Get_Info             (Item : Deposit_Type) return String;

   procedure Set_Date             (Item : in out Deposit_Type; Value : Time_Type);
   procedure Set_Amount           (Item : in out Deposit_Type; Value : Amount_Type);
   procedure Set_Info             (Item : in out Deposit_Type; Value : String);

   package Deposit_Vectors renames Model.Deposits.Deposit_Vectors;

   type Deposit_List_Type is new Deposit_Vectors.Vector with null record;

   procedure Load (Item : in out Deposit_List_Type);
   procedure Load (Item : in out Deposit_List_Type; Lease : Lease_Type);
   procedure Load (Item : in out Deposit_List_Type; Lease : Lease_Record_Type);
   function Count (Item : Deposit_List_Type) return Natural;

private
   type Deposit_Type is new Object_Type with record
      Data : Deposit_Record_Type;
   end record;

   overriding function Stored_Id (Item : Deposit_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Deposit_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Deposit_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Deposit_Type; Key : Lifecycle_Key);
end IMO.Deposits;
