with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Invoices;
with IMO.Core.Buildings;

package body IMO.Invoices is

   procedure Create (Item : in out Invoice_Type; Building : Buildings.Building_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Building_Id : constant Id_Type := Building.Get_Id;
   begin
      Core.Buildings.Require_Building (Building_Id);
      Item.Data := (Building_Id => Building_Id, others => <>);
      Item.Session := Session;
   end Create;

   procedure Create (Item : in out Invoice_Type; Building : Buildings.Building_Type;
                     Transaction : IMO.Bank_Transactions.Bank_Transaction_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Building_Id : constant Id_Type := Building.Get_Id;
      Transaction_Id : constant Id_Type := Transaction.Get_Id;
   begin
      Item.Data := Core.Invoices.New_From_Bank_Transaction (Building_Id, Transaction_Id);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Invoice_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Invoice_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Invoices.Get_Invoice (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Invoice_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Invoices.Save_Invoice (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Invoice_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Invoices.Delete_Invoice (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Building_Id (Item : Invoice_Type) return Id_Type is
     (Item.Data.Building_Id);
   function Get_Number (Item : Invoice_Type) return String is
     (To_String (Item.Data.Number));
   function Get_Date (Item : Invoice_Type) return Time_Type is
     (Item.Data.Date);
   function Get_Due_Date (Item : Invoice_Type) return Time_Type is
     (Item.Data.Due_Date);
   function Get_Supplier (Item : Invoice_Type) return String is
     (To_String (Item.Data.Supplier));
   function Get_Amount (Item : Invoice_Type) return Amount_Type is
     (Item.Data.Amount);
   function Get_Info (Item : Invoice_Type) return String is
     (To_String (Item.Data.Info));
   function Get_Allocatable (Item : Invoice_Type) return Boolean is
     (Item.Data.Allocatable);
   function Get_Bank_Transaction_Id (Item : Invoice_Type) return Id_Type is
     (Item.Data.Bank_Transaction_Id);

   procedure Set_Number (Item : in out Invoice_Type; Value : String) is
   begin
      Item.Data.Number := To_Unbounded_String (Value);
   end Set_Number;

   procedure Set_Date (Item : in out Invoice_Type; Value : Time_Type) is
   begin
      Item.Data.Date := Value;
   end Set_Date;

   procedure Set_Due_Date (Item : in out Invoice_Type; Value : Time_Type) is
   begin
      Item.Data.Due_Date := Value;
   end Set_Due_Date;

   procedure Set_Supplier (Item : in out Invoice_Type; Value : String) is
   begin
      Item.Data.Supplier := To_Unbounded_String (Value);
   end Set_Supplier;

   procedure Set_Amount (Item : in out Invoice_Type; Value : Amount_Type) is
   begin
      Item.Data.Amount := Value;
   end Set_Amount;

   procedure Set_Info (Item : in out Invoice_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Set_Allocatable (Item : in out Invoice_Type; Value : Boolean) is
   begin
      Item.Data.Allocatable := Value;
   end Set_Allocatable;

   procedure Load (Item : in out Invoice_List_Type) is
      Data : Invoice_Vectors.Vector := Core.Invoices.Get_Invoice_List;
   begin
      Invoice_Vectors.Move (Invoice_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Building
     (Item : in out Invoice_List_Type; Building_Id : Id_Type)
   is
      Data : Invoice_Vectors.Vector := Core.Invoices.Get_Invoice_List_From_Building_Id (Building_Id);
   begin
      Invoice_Vectors.Move (Invoice_Vectors.Vector (Item), Data);
   end Load_For_Building;

   procedure Load (Item : in out Invoice_List_Type; Building : Buildings.Building_Type) is
   begin
      Load_For_Building (Item, Building.Get_Id);
   end Load;

   procedure Load (Item : in out Invoice_List_Type; Building : Buildings.Building_Record_Type) is
   begin
      Load_For_Building (Item, Building.Id);
   end Load;

   function Count (Item : Invoice_List_Type) return Natural is (Natural (Item.Length));
end IMO.Invoices;
