with IMO.Types; use IMO.Types;
with IMO.Model.Bank_Accounts; use IMO.Model.Bank_Accounts;

package IMO.Bank_Accounts is
   subtype Bank_Account_Record_Type is Model.Bank_Accounts.Bank_Account_Record_Type;

   function "=" (Left, Right : Bank_Account_Record_Type) return Boolean
     renames Model.Bank_Accounts."=";

   type Bank_Account_Type is new Object_Type with private;

   procedure Create (Item : in out Bank_Account_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Name (Item : Bank_Account_Type) return String;
   function Get_Bank_Name (Item : Bank_Account_Type) return String;
   function Get_Account_Holder (Item : Bank_Account_Type) return String;
   function Get_IBAN (Item : Bank_Account_Type) return String;
   function Get_BIC (Item : Bank_Account_Type) return String;
   function Get_Currency (Item : Bank_Account_Type) return String;
   function Get_Info (Item : Bank_Account_Type) return String;

   procedure Set_Name (Item : in out Bank_Account_Type; Value : String);
   procedure Set_Bank_Name (Item : in out Bank_Account_Type; Value : String);
   procedure Set_Account_Holder (Item : in out Bank_Account_Type; Value : String);
   procedure Set_IBAN (Item : in out Bank_Account_Type; Value : String);
   procedure Set_BIC (Item : in out Bank_Account_Type; Value : String);
   procedure Set_Currency (Item : in out Bank_Account_Type; Value : String);
   procedure Set_Info (Item : in out Bank_Account_Type; Value : String);

   package Bank_Account_Vectors renames Model.Bank_Accounts.Bank_Account_Vectors;

   type Bank_Account_List_Type is new Bank_Account_Vectors.Vector with null record;

   procedure Load (Item : in out Bank_Account_List_Type);
   function Count (Item : Bank_Account_List_Type) return Natural;

private
   type Bank_Account_Type is new Object_Type with record
      Data : Bank_Account_Record_Type;
   end record;

   overriding function Stored_Id (Item : Bank_Account_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Bank_Account_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Bank_Account_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Bank_Account_Type; Key : Lifecycle_Key);
end IMO.Bank_Accounts;
