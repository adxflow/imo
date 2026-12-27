with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Tenants;

package body IMO.Tenants is

   procedure Create (Item : in out Tenant_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
   begin
      Item.Data := (others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Tenant_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Tenant_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Tenants.Get_Tenant (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Tenant_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Tenants.Save_Tenant (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Tenant_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Tenants.Delete_Tenant (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Salutation (Item : Tenant_Type) return String is
     (To_String (Item.Data.Salutation));
   function Get_First_Name (Item : Tenant_Type) return String is
     (To_String (Item.Data.First_Name));
   function Get_Last_Name (Item : Tenant_Type) return String is
     (To_String (Item.Data.Last_Name));
   function Get_Email (Item : Tenant_Type) return String is
     (To_String (Item.Data.Email));
   function Get_Phone (Item : Tenant_Type) return String is
     (To_String (Item.Data.Phone));
   function Get_Account_Name (Item : Tenant_Type) return String is
     (To_String (Item.Data.Account_Name));
   function Get_IBAN (Item : Tenant_Type) return String is
     (To_String (Item.Data.IBAN));
   function Get_BIC (Item : Tenant_Type) return String is
     (To_String (Item.Data.BIC));
   function Get_Info (Item : Tenant_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Salutation (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Salutation := To_Unbounded_String (Value);
   end Set_Salutation;

   procedure Set_First_Name (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.First_Name := To_Unbounded_String (Value);
   end Set_First_Name;

   procedure Set_Last_Name (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Last_Name := To_Unbounded_String (Value);
   end Set_Last_Name;

   procedure Set_Email (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Email := To_Unbounded_String (Value);
   end Set_Email;

   procedure Set_Phone (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Phone := To_Unbounded_String (Value);
   end Set_Phone;

   procedure Set_Account_Name (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Account_Name := To_Unbounded_String (Value);
   end Set_Account_Name;

   procedure Set_IBAN (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.IBAN := To_Unbounded_String (Value);
   end Set_IBAN;

   procedure Set_BIC (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.BIC := To_Unbounded_String (Value);
   end Set_BIC;

   procedure Set_Info (Item : in out Tenant_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Tenant_List_Type) is
      Data : Tenant_Vectors.Vector := Core.Tenants.Get_Tenant_List;
   begin
      Tenant_Vectors.Move (Tenant_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Tenant_List_Type) return Natural is (Natural (Item.Length));
end IMO.Tenants;
