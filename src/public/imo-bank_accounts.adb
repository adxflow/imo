with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Bank_Accounts;

package body IMO.Bank_Accounts is

   procedure Create (Item : in out Bank_Account_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
   begin
      Item.Data := (others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Bank_Account_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Bank_Account_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Bank_Accounts.Get_Bank_Account (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Bank_Account_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Bank_Accounts.Save_Bank_Account (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Bank_Account_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Bank_Accounts.Delete_Bank_Account (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Name (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.Name));
   function Get_Bank_Name (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.Bank_Name));
   function Get_Account_Holder (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.Account_Holder));
   function Get_IBAN (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.IBAN));
   function Get_BIC (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.BIC));
   function Get_Currency (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.Currency));
   function Get_Info (Item : Bank_Account_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Name (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Bank_Name (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.Bank_Name := To_Unbounded_String (Value);
   end Set_Bank_Name;

   procedure Set_Account_Holder (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.Account_Holder := To_Unbounded_String (Value);
   end Set_Account_Holder;

   procedure Set_IBAN (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.IBAN := To_Unbounded_String (Value);
   end Set_IBAN;

   procedure Set_BIC (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.BIC := To_Unbounded_String (Value);
   end Set_BIC;

   procedure Set_Currency (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.Currency := To_Unbounded_String (Value);
   end Set_Currency;

   procedure Set_Info (Item : in out Bank_Account_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Bank_Account_List_Type) is
      Data : Bank_Account_Vectors.Vector := Core.Bank_Accounts.Get_Bank_Account_List;
   begin
      Bank_Account_Vectors.Move (Bank_Account_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Bank_Account_List_Type) return Natural is (Natural (Item.Length));
end IMO.Bank_Accounts;
