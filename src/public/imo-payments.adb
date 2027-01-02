with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Payments;
with IMO.Core.Leases;

package body IMO.Payments is

   procedure Assign_Bank_Transactions (Result : out Assignment_Result_Type) is
   begin
      Core.Payments.Assign_Bank_Transactions (Result);
   end Assign_Bank_Transactions;

   procedure Create (Item : in out Payment_Type; Lease : Leases.Lease_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Lease_Id : constant Id_Type := Lease.Get_Id;
   begin
      Core.Leases.Require_Lease (Lease_Id);
      Item.Data := (Lease_Id => Lease_Id, others => <>);
      Item.Session := Session;
   end Create;

   function Suggested_Lease_Id (Transaction : IMO.Bank_Transactions.Bank_Transaction_Type)
     return Id_Type is
     (Core.Payments.Suggested_Lease_Id (Transaction.Get_Id));

   procedure Create (Item : in out Payment_Type; Lease : Leases.Lease_Type;
                     Transaction : IMO.Bank_Transactions.Bank_Transaction_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
   begin
      Item.Data := Core.Payments.New_From_Bank_Transaction (Lease.Get_Id, Transaction.Get_Id);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Payment_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Payment_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Payments.Get_Payment (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Payment_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Payments.Save_Payment (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Payment_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Payments.Delete_Payment (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Bank_Transaction_Id (Item : Payment_Type) return Id_Type is
     (Item.Data.Bank_Transaction_Id);

   function Get_Lease_Id (Item : Payment_Type) return Id_Type is
     (Item.Data.Lease_Id);
   function Get_Date (Item : Payment_Type) return Time_Type is
     (Item.Data.Date);
   function Get_Amount (Item : Payment_Type) return Amount_Type is
     (Item.Data.Amount);
   function Get_Reference (Item : Payment_Type) return String is
     (To_String (Item.Data.Reference));
   function Get_Info (Item : Payment_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Date (Item : in out Payment_Type; Value : Time_Type) is
   begin
      Item.Data.Date := Value;
   end Set_Date;

   procedure Set_Amount (Item : in out Payment_Type; Value : Amount_Type) is
   begin
      Item.Data.Amount := Value;
   end Set_Amount;

   procedure Set_Reference (Item : in out Payment_Type; Value : String) is
   begin
      Item.Data.Reference := To_Unbounded_String (Value);
   end Set_Reference;

   procedure Set_Info (Item : in out Payment_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Delete_Payments (Items : Payment_List_Type) is
   begin
      Core.Payments.Delete_Payments (Payment_Vectors.Vector (Items));
   end Delete_Payments;

   procedure Load (Item : in out Payment_List_Type) is
      Data : Payment_Vectors.Vector := Core.Payments.Get_Payment_List;
   begin
      Payment_Vectors.Move (Payment_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Lease (Item : in out Payment_List_Type; Lease_Id : Id_Type) is
      Data : Payment_Vectors.Vector := Core.Payments.Get_Payment_List_From_Lease_Id (Lease_Id);
   begin
      Payment_Vectors.Move (Payment_Vectors.Vector (Item), Data);
   end Load_For_Lease;

   procedure Load (Item : in out Payment_List_Type; Lease : Leases.Lease_Type) is
   begin
      Load_For_Lease (Item, Lease.Get_Id);
   end Load;

   procedure Load (Item : in out Payment_List_Type; Lease : Leases.Lease_Record_Type) is
   begin
      Load_For_Lease (Item, Lease.Id);
   end Load;

   function Count (Item : Payment_List_Type) return Natural is (Natural (Item.Length));
end IMO.Payments;
