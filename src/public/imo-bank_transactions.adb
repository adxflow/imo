with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Bank_Transactions;
with IMO.Core.Bank_Accounts;

package body IMO.Bank_Transactions is

   procedure Create (Item : in out Bank_Transaction_Type; Bank_Account : Bank_Accounts.Bank_Account_Type) is
      Session : constant Session_Type := Prepare_Bind (Item);
      Bank_Account_Id : constant Id_Type := Bank_Account.Get_Id;
   begin
      Core.Bank_Accounts.Require_Bank_Account (Bank_Account_Id);
      Item.Data := (Bank_Account_Id => Bank_Account_Id, others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Bank_Transaction_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Bank_Transaction_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Bank_Transactions.Get_Bank_Transaction (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Bank_Transaction_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Bank_Transactions.Save_Bank_Transaction (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Bank_Transaction_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Bank_Transactions.Delete_Bank_Transaction (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Bank_Account_Id (Item : Bank_Transaction_Type) return Id_Type is
     (Item.Data.Bank_Account_Id);
   function Get_Booking_Date (Item : Bank_Transaction_Type) return Time_Type is
     (Item.Data.Booking_Date);
   function Get_Value_Date (Item : Bank_Transaction_Type) return Time_Type is
     (Item.Data.Value_Date);
   function Get_Booking_Text (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Booking_Text));
   function Get_Purpose (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Purpose));
   function Get_Creditor_Id (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Creditor_Id));
   function Get_Mandate_Reference (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Mandate_Reference));
   function Get_End_To_End_Reference (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.End_To_End_Reference));
   function Get_Counterparty_Name (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Counterparty_Name));
   function Get_Counterparty_IBAN (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Counterparty_IBAN));
   function Get_Counterparty_BIC (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Counterparty_BIC));
   function Get_Amount (Item : Bank_Transaction_Type) return Amount_Type is
     (Item.Data.Amount);
   function Get_Currency (Item : Bank_Transaction_Type) return String is
     (To_String (Item.Data.Currency));
   function Get_Booked (Item : Bank_Transaction_Type) return Boolean is
     (Item.Data.Booked);

   procedure Set_Booking_Date (Item : in out Bank_Transaction_Type; Value : Time_Type) is
   begin
      Item.Data.Booking_Date := Value;
   end Set_Booking_Date;

   procedure Set_Value_Date (Item : in out Bank_Transaction_Type; Value : Time_Type) is
   begin
      Item.Data.Value_Date := Value;
   end Set_Value_Date;

   procedure Set_Booking_Text (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Booking_Text := To_Unbounded_String (Value);
   end Set_Booking_Text;

   procedure Set_Purpose (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Purpose := To_Unbounded_String (Value);
   end Set_Purpose;

   procedure Set_Creditor_Id (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Creditor_Id := To_Unbounded_String (Value);
   end Set_Creditor_Id;

   procedure Set_Mandate_Reference (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Mandate_Reference := To_Unbounded_String (Value);
   end Set_Mandate_Reference;

   procedure Set_End_To_End_Reference (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.End_To_End_Reference := To_Unbounded_String (Value);
   end Set_End_To_End_Reference;

   procedure Set_Counterparty_Name (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Counterparty_Name := To_Unbounded_String (Value);
   end Set_Counterparty_Name;

   procedure Set_Counterparty_IBAN (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Counterparty_IBAN := To_Unbounded_String (Value);
   end Set_Counterparty_IBAN;

   procedure Set_Counterparty_BIC (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Counterparty_BIC := To_Unbounded_String (Value);
   end Set_Counterparty_BIC;

   procedure Set_Amount (Item : in out Bank_Transaction_Type; Value : Amount_Type) is
   begin
      Item.Data.Amount := Value;
   end Set_Amount;

   procedure Set_Currency (Item : in out Bank_Transaction_Type; Value : String) is
   begin
      Item.Data.Currency := To_Unbounded_String (Value);
   end Set_Currency;

   procedure Set_Booked (Item : in out Bank_Transaction_Type; Value : Boolean) is
   begin
      Item.Data.Booked := Value;
   end Set_Booked;

   procedure Delete_Bank_Transactions (Items : Bank_Transaction_List_Type) is
   begin
      Core.Bank_Transactions.Delete_Bank_Transactions (Bank_Transaction_Vectors.Vector (Items));
   end Delete_Bank_Transactions;

   procedure Load (Item : in out Bank_Transaction_List_Type) is
      Data : Bank_Transaction_Vectors.Vector := Core.Bank_Transactions.Get_Bank_Transaction_List;
   begin
      Bank_Transaction_Vectors.Move (Bank_Transaction_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Bank_Account (Item : in out Bank_Transaction_List_Type; Bank_Account_Id : Id_Type) is
      Data : Bank_Transaction_Vectors.Vector := Core.Bank_Transactions.Get_Bank_Transaction_List_From_Bank_Account_Id (Bank_Account_Id);
   begin
      Bank_Transaction_Vectors.Move (Bank_Transaction_Vectors.Vector (Item), Data);
   end Load_For_Bank_Account;

   procedure Load (Item : in out Bank_Transaction_List_Type; Bank_Account : Bank_Accounts.Bank_Account_Type) is
   begin
      Load_For_Bank_Account (Item, Bank_Account.Get_Id);
   end Load;

   procedure Load (Item : in out Bank_Transaction_List_Type; Bank_Account : Bank_Accounts.Bank_Account_Record_Type) is
   begin
      Load_For_Bank_Account (Item, Bank_Account.Id);
   end Load;

   function Count (Item : Bank_Transaction_List_Type) return Natural is (Natural (Item.Length));
end IMO.Bank_Transactions;
