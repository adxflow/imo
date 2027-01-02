with IMO.Types; use IMO.Types;
with IMO.Model.Bank_Transactions; use IMO.Model.Bank_Transactions;
with IMO.Bank_Accounts; use IMO.Bank_Accounts;

package IMO.Bank_Transactions is
   subtype Bank_Transaction_Record_Type is Model.Bank_Transactions.Bank_Transaction_Record_Type;

   function "=" (Left, Right : Bank_Transaction_Record_Type) return Boolean
     renames Model.Bank_Transactions."=";

   type Bank_Transaction_Type is new Object_Type with private;

   procedure Create (Item : in out Bank_Transaction_Type; Bank_Account : Bank_Account_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Bank_Account_Id (Item : Bank_Transaction_Type) return Id_Type;
   function Get_Booking_Date (Item : Bank_Transaction_Type) return Time_Type;
   function Get_Value_Date (Item : Bank_Transaction_Type) return Time_Type;
   function Get_Booking_Text (Item : Bank_Transaction_Type) return String;
   function Get_Purpose (Item : Bank_Transaction_Type) return String;
   function Get_Creditor_Id (Item : Bank_Transaction_Type) return String;
   function Get_Mandate_Reference (Item : Bank_Transaction_Type) return String;
   function Get_End_To_End_Reference (Item : Bank_Transaction_Type) return String;
   function Get_Counterparty_Name (Item : Bank_Transaction_Type) return String;
   function Get_Counterparty_IBAN (Item : Bank_Transaction_Type) return String;
   function Get_Counterparty_BIC (Item : Bank_Transaction_Type) return String;
   function Get_Amount (Item : Bank_Transaction_Type) return Amount_Type;
   function Get_Currency (Item : Bank_Transaction_Type) return String;
   function Get_Booked (Item : Bank_Transaction_Type) return Boolean;

   procedure Set_Booking_Date (Item : in out Bank_Transaction_Type; Value : Time_Type);
   procedure Set_Value_Date (Item : in out Bank_Transaction_Type; Value : Time_Type);
   procedure Set_Booking_Text (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Purpose (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Creditor_Id (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Mandate_Reference (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_End_To_End_Reference (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Counterparty_Name (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Counterparty_IBAN (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Counterparty_BIC (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Amount (Item : in out Bank_Transaction_Type; Value : Amount_Type);
   procedure Set_Currency (Item : in out Bank_Transaction_Type; Value : String);
   procedure Set_Booked (Item : in out Bank_Transaction_Type; Value : Boolean);

   package Bank_Transaction_Vectors renames Model.Bank_Transactions.Bank_Transaction_Vectors;

   type Bank_Transaction_List_Type is new Bank_Transaction_Vectors.Vector with null record;

   -- Explicit atomic deletion of exactly the unchanged saved records in the
   -- provided snapshot. Detach linked payments and invoices in the same
   -- transaction; retain their data and all accounts. Single-object Delete stays restricted.
   procedure Delete_Bank_Transactions (Items : Bank_Transaction_List_Type);

   procedure Load (Item : in out Bank_Transaction_List_Type);
   procedure Load (Item : in out Bank_Transaction_List_Type; Bank_Account : Bank_Account_Type);
   procedure Load (Item : in out Bank_Transaction_List_Type; Bank_Account : Bank_Account_Record_Type);
   function Count (Item : Bank_Transaction_List_Type) return Natural;

private
   type Bank_Transaction_Type is new Object_Type with record
      Data : Bank_Transaction_Record_Type;
   end record;

   overriding function Stored_Id (Item : Bank_Transaction_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Bank_Transaction_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Bank_Transaction_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Bank_Transaction_Type; Key : Lifecycle_Key);
end IMO.Bank_Transactions;
