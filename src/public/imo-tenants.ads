with IMO.Types; use IMO.Types;
with IMO.Model.Tenants; use IMO.Model.Tenants;

package IMO.Tenants is
   subtype Tenant_Record_Type is Model.Tenants.Tenant_Record_Type;

   function "=" (Left, Right : Tenant_Record_Type) return Boolean
     renames Model.Tenants."=";

   type Tenant_Type is new Object_Type with private;

   procedure Create (Item : in out Tenant_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Salutation       (Item : Tenant_Type) return String;
   function Get_First_Name       (Item : Tenant_Type) return String;
   function Get_Last_Name        (Item : Tenant_Type) return String;
   function Get_Email            (Item : Tenant_Type) return String;
   function Get_Phone            (Item : Tenant_Type) return String;
   function Get_Account_Name     (Item : Tenant_Type) return String;
   function Get_IBAN             (Item : Tenant_Type) return String;
   function Get_BIC              (Item : Tenant_Type) return String;
   function Get_Info             (Item : Tenant_Type) return String;

   procedure Set_Salutation       (Item : in out Tenant_Type; Value : String);
   procedure Set_First_Name       (Item : in out Tenant_Type; Value : String);
   procedure Set_Last_Name        (Item : in out Tenant_Type; Value : String);
   procedure Set_Email            (Item : in out Tenant_Type; Value : String);
   procedure Set_Phone            (Item : in out Tenant_Type; Value : String);
   procedure Set_Account_Name     (Item : in out Tenant_Type; Value : String);
   procedure Set_IBAN             (Item : in out Tenant_Type; Value : String);
   procedure Set_BIC              (Item : in out Tenant_Type; Value : String);
   procedure Set_Info             (Item : in out Tenant_Type; Value : String);

   package Tenant_Vectors renames Model.Tenants.Tenant_Vectors;

   type Tenant_List_Type is new Tenant_Vectors.Vector with null record;

   procedure Load (Item : in out Tenant_List_Type);
   function Count (Item : Tenant_List_Type) return Natural;

private
   type Tenant_Type is new Object_Type with record
      Data : Tenant_Record_Type;
   end record;

   overriding function Stored_Id (Item : Tenant_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Tenant_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Tenant_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Tenant_Type; Key : Lifecycle_Key);
end IMO.Tenants;
