with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Billing;
with IMO.Core.Leases;

package body IMO.Billing is

   procedure Create (Item : in out Billing_Type; Lease : Leases.Lease_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Lease_Id : constant Id_Type := Lease.Get_Id;
   begin
      Core.Leases.Require_Lease (Lease_Id);
      Item.Data := (Lease_Id => Lease_Id, others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Billing_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Billing_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Billing.Get_Billing (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Billing_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Billing.Save_Billing (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Billing_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Billing.Delete_Billing (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Lease_Id (Item : Billing_Type) return Id_Type is
     (Item.Data.Lease_Id);
   function Get_Start_Date (Item : Billing_Type) return Time_Type is
     (Item.Data.Start_Date);
   function Get_End_Date (Item : Billing_Type) return Time_Type is
     (Item.Data.End_Date);
   function Get_Costs (Item : Billing_Type) return Amount_Type is
     (Item.Data.Costs);
   function Get_Prepayments (Item : Billing_Type) return Amount_Type is
     (Item.Data.Prepayments);
   function Get_Info (Item : Billing_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Start_Date (Item : in out Billing_Type; Value : Time_Type) is
   begin
      Item.Data.Start_Date := Value;
   end Set_Start_Date;

   procedure Set_End_Date (Item : in out Billing_Type; Value : Time_Type) is
   begin
      Item.Data.End_Date := Value;
   end Set_End_Date;

   procedure Set_Costs (Item : in out Billing_Type; Value : Amount_Type) is
   begin
      Item.Data.Costs := Value;
   end Set_Costs;

   procedure Set_Prepayments (Item : in out Billing_Type; Value : Amount_Type) is
   begin
      Item.Data.Prepayments := Value;
   end Set_Prepayments;

   procedure Set_Info (Item : in out Billing_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   function Get_Balance (Item : Billing_Record_Type) return Amount_Type is
     (Core.Billing.Get_Balance (Item));

   function Get_Balance (Item : Billing_Type) return Amount_Type is
     (Core.Billing.Get_Balance (Item.Data));

   procedure Load (Item : in out Billing_List_Type) is
      Data : Billing_Vectors.Vector := Core.Billing.Get_Billing_List;
   begin
      Billing_Vectors.Move (Billing_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Lease (Item : in out Billing_List_Type; Lease_Id : Id_Type) is
      Data : Billing_Vectors.Vector := Core.Billing.Get_Billing_List_From_Lease_Id (Lease_Id);
   begin
      Billing_Vectors.Move (Billing_Vectors.Vector (Item), Data);
   end Load_For_Lease;

   procedure Load (Item : in out Billing_List_Type; Lease : Leases.Lease_Type) is
   begin
      Load_For_Lease (Item, Lease.Get_Id);
   end Load;

   procedure Load (Item : in out Billing_List_Type; Lease : Leases.Lease_Record_Type) is
   begin
      Load_For_Lease (Item, Lease.Id);
   end Load;

   function Count (Item : Billing_List_Type) return Natural is (Natural (Item.Length));
end IMO.Billing;
