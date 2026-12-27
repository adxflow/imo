with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Rents;
with IMO.Core.Leases;

package body IMO.Rents is

   procedure Create (Item : in out Rent_Type; Lease : Leases.Lease_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Lease_Id : constant Id_Type := Lease.Get_Id;
   begin
      Core.Leases.Require_Lease (Lease_Id);
      declare
         Saved : constant Leases.Lease_Record_Type := Core.Leases.Get_Lease (Lease_Id);
      begin
         Item.Data := (Lease_Id => Lease_Id, Base_Rent => Saved.Base_Rent,
                       Service_Charges => Saved.Service_Charges, others => <>);
      end;
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Rent_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Rent_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Rents.Get_Rent (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Rent_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Rents.Save_Rent (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Rent_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Rents.Delete_Rent (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Lease_Id (Item : Rent_Type) return Id_Type is
     (Item.Data.Lease_Id);
   function Get_Month (Item : Rent_Type) return Time_Type is
     (Item.Data.Month);
   function Get_Base_Rent (Item : Rent_Type) return Amount_Type is
     (Item.Data.Base_Rent);
   function Get_Service_Charges (Item : Rent_Type) return Amount_Type is
     (Item.Data.Service_Charges);
   function Get_Info (Item : Rent_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Month (Item : in out Rent_Type; Value : Time_Type) is
   begin
      Item.Data.Month := Value;
   end Set_Month;

   procedure Set_Base_Rent (Item : in out Rent_Type; Value : Amount_Type) is
   begin
      Item.Data.Base_Rent := Value;
   end Set_Base_Rent;

   procedure Set_Service_Charges (Item : in out Rent_Type; Value : Amount_Type) is
   begin
      Item.Data.Service_Charges := Value;
   end Set_Service_Charges;

   procedure Set_Info (Item : in out Rent_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   function Get_Total (Item : Rent_Record_Type) return Amount_Type is
     (Core.Rents.Get_Total (Item));

   function Get_Total (Item : Rent_Type) return Amount_Type is
     (Core.Rents.Get_Total (Item.Data));

   procedure Load (Item : in out Rent_List_Type) is
      Data : Rent_Vectors.Vector := Core.Rents.Get_Rent_List;
   begin
      Rent_Vectors.Move (Rent_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Lease (Item : in out Rent_List_Type; Lease_Id : Id_Type) is
      Data : Rent_Vectors.Vector := Core.Rents.Get_Rent_List_From_Lease_Id (Lease_Id);
   begin
      Rent_Vectors.Move (Rent_Vectors.Vector (Item), Data);
   end Load_For_Lease;

   procedure Load (Item : in out Rent_List_Type; Lease : Leases.Lease_Type) is
   begin
      Load_For_Lease (Item, Lease.Get_Id);
   end Load;

   procedure Load (Item : in out Rent_List_Type; Lease : Leases.Lease_Record_Type) is
   begin
      Load_For_Lease (Item, Lease.Id);
   end Load;

   function Count (Item : Rent_List_Type) return Natural is (Natural (Item.Length));
end IMO.Rents;
