with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Leases;
with IMO.Core.Units;
with IMO.Core.Tenants;

package body IMO.Leases is

   procedure Create (Item : in out Lease_Type; Unit : Units.Unit_Type; Tenant : Tenants.Tenant_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Unit_Id : constant Id_Type := Unit.Get_Id;
      Tenant_Id : constant Id_Type := Tenant.Get_Id;
   begin
      Core.Units.Require_Unit (Unit_Id);
      Core.Tenants.Require_Tenant (Tenant_Id);
      Item.Data := (Unit_Id => Unit_Id, Tenant_Id => Tenant_Id, others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Lease_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Lease_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Leases.Get_Lease (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Lease_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Leases.Save_Lease (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Lease_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Leases.Delete_Lease (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Unit_Id (Item : Lease_Type) return Id_Type is
     (Item.Data.Unit_Id);
   function Get_Tenant_Id (Item : Lease_Type) return Id_Type is
     (Item.Data.Tenant_Id);
   function Get_Start_Date (Item : Lease_Type) return Time_Type is
     (Item.Data.Start_Date);
   function Get_End_Date (Item : Lease_Type) return Time_Type is
     (Item.Data.End_Date);
   function Get_Base_Rent (Item : Lease_Type) return Amount_Type is
     (Item.Data.Base_Rent);
   function Get_Service_Charges (Item : Lease_Type) return Amount_Type is
     (Item.Data.Service_Charges);
   function Get_Deposit (Item : Lease_Type) return Amount_Type is
     (Item.Data.Deposit);
   function Get_Info (Item : Lease_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Start_Date (Item : in out Lease_Type; Value : Time_Type) is
   begin
      Item.Data.Start_Date := Value;
   end Set_Start_Date;

   procedure Set_End_Date (Item : in out Lease_Type; Value : Time_Type) is
   begin
      Item.Data.End_Date := Value;
   end Set_End_Date;

   procedure Set_Base_Rent (Item : in out Lease_Type; Value : Amount_Type) is
   begin
      Item.Data.Base_Rent := Value;
   end Set_Base_Rent;

   procedure Set_Service_Charges (Item : in out Lease_Type; Value : Amount_Type) is
   begin
      Item.Data.Service_Charges := Value;
   end Set_Service_Charges;

   procedure Set_Deposit (Item : in out Lease_Type; Value : Amount_Type) is
   begin
      Item.Data.Deposit := Value;
   end Set_Deposit;

   procedure Set_Info (Item : in out Lease_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   function Get_Rent_Total (Item : Lease_Type) return Amount_Type is
     (Core.Leases.Get_Rent_Total (Item.Get_Id));

   function Get_Payment_Total (Item : Lease_Type) return Amount_Type is
     (Core.Leases.Get_Payment_Total (Item.Get_Id));

   function Get_Balance (Item : Lease_Type) return Amount_Type is
     (Core.Leases.Get_Balance (Item.Get_Id));

   function Get_Deposit_Balance (Item : Lease_Type) return Amount_Type is
     (Core.Leases.Get_Deposit_Balance (Item.Get_Id));

   procedure Load (Item : in out Lease_List_Type) is
      Data : Lease_Vectors.Vector := Core.Leases.Get_Lease_List;
   begin
      Lease_Vectors.Move (Lease_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Unit (Item : in out Lease_List_Type; Unit_Id : Id_Type) is
      Data : Lease_Vectors.Vector := Core.Leases.Get_Lease_List_From_Unit_Id (Unit_Id);
   begin
      Lease_Vectors.Move (Lease_Vectors.Vector (Item), Data);
   end Load_For_Unit;

   procedure Load (Item : in out Lease_List_Type; Unit : Units.Unit_Type) is
   begin
      Load_For_Unit (Item, Unit.Get_Id);
   end Load;

   procedure Load (Item : in out Lease_List_Type; Unit : Units.Unit_Record_Type) is
   begin
      Load_For_Unit (Item, Unit.Id);
   end Load;

   procedure Load_For_Tenant (Item : in out Lease_List_Type; Tenant_Id : Id_Type) is
      Data : Lease_Vectors.Vector := Core.Leases.Get_Lease_List_From_Tenant_Id (Tenant_Id);
   begin
      Lease_Vectors.Move (Lease_Vectors.Vector (Item), Data);
   end Load_For_Tenant;

   procedure Load (Item : in out Lease_List_Type; Tenant : Tenants.Tenant_Type) is
   begin
      Load_For_Tenant (Item, Tenant.Get_Id);
   end Load;

   procedure Load (Item : in out Lease_List_Type; Tenant : Tenants.Tenant_Record_Type) is
   begin
      Load_For_Tenant (Item, Tenant.Id);
   end Load;

   function Count (Item : Lease_List_Type) return Natural is (Natural (Item.Length));
end IMO.Leases;
