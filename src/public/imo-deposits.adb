with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Deposits;
with IMO.Core.Leases;

package body IMO.Deposits is

   procedure Create (Item : in out Deposit_Type; Lease : Leases.Lease_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Lease_Id : constant Id_Type := Lease.Get_Id;
   begin
      Core.Leases.Require_Lease (Lease_Id);
      Item.Data := (Lease_Id => Lease_Id, others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Deposit_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Deposit_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Deposits.Get_Deposit (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Deposit_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Deposits.Save_Deposit (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Deposit_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Deposits.Delete_Deposit (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Lease_Id (Item : Deposit_Type) return Id_Type is
     (Item.Data.Lease_Id);
   function Get_Date (Item : Deposit_Type) return Time_Type is
     (Item.Data.Date);
   function Get_Amount (Item : Deposit_Type) return Amount_Type is
     (Item.Data.Amount);
   function Get_Info (Item : Deposit_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Date (Item : in out Deposit_Type; Value : Time_Type) is
   begin
      Item.Data.Date := Value;
   end Set_Date;

   procedure Set_Amount (Item : in out Deposit_Type; Value : Amount_Type) is
   begin
      Item.Data.Amount := Value;
   end Set_Amount;

   procedure Set_Info (Item : in out Deposit_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Deposit_List_Type) is
      Data : Deposit_Vectors.Vector := Core.Deposits.Get_Deposit_List;
   begin
      Deposit_Vectors.Move (Deposit_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Lease (Item : in out Deposit_List_Type; Lease_Id : Id_Type) is
      Data : Deposit_Vectors.Vector := Core.Deposits.Get_Deposit_List_From_Lease_Id (Lease_Id);
   begin
      Deposit_Vectors.Move (Deposit_Vectors.Vector (Item), Data);
   end Load_For_Lease;

   procedure Load (Item : in out Deposit_List_Type; Lease : Leases.Lease_Type) is
   begin
      Load_For_Lease (Item, Lease.Get_Id);
   end Load;

   procedure Load (Item : in out Deposit_List_Type; Lease : Leases.Lease_Record_Type) is
   begin
      Load_For_Lease (Item, Lease.Id);
   end Load;

   function Count (Item : Deposit_List_Type) return Natural is (Natural (Item.Length));
end IMO.Deposits;
