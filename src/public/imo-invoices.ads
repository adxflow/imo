with IMO.Types; use IMO.Types;
with IMO.Model.Invoices; use IMO.Model.Invoices;
with IMO.Buildings; use IMO.Buildings;
with IMO.Bank_Transactions;

package IMO.Invoices is
   subtype Amount_Type is Model.Invoices.Amount_Type;

   subtype Invoice_Record_Type is Model.Invoices.Invoice_Record_Type;

   function "=" (Left, Right : Invoice_Record_Type) return Boolean
     renames Model.Invoices."=";

   type Invoice_Type is new Object_Type with private;

   procedure Create (Item : in out Invoice_Type; Building : Building_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   -- Create a detached draft from an eligible, saved and unassigned expense.
   -- The actual invoice number and any corrections are supplied before Save.
   procedure Create (Item : in out Invoice_Type; Building : Building_Type;
                     Transaction : IMO.Bank_Transactions.Bank_Transaction_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Building_Id (Item : Invoice_Type) return Id_Type;
   function Get_Number     (Item : Invoice_Type) return String;
   function Get_Date       (Item : Invoice_Type) return Time_Type;
   function Get_Due_Date   (Item : Invoice_Type) return Time_Type;
   function Get_Supplier   (Item : Invoice_Type) return String;
   function Get_Amount     (Item : Invoice_Type) return Amount_Type;
   function Get_Info       (Item : Invoice_Type) return String;
   function Get_Allocatable (Item : Invoice_Type) return Boolean;
   function Get_Bank_Transaction_Id (Item : Invoice_Type) return Id_Type;

   procedure Set_Number     (Item : in out Invoice_Type; Value : String);
   procedure Set_Date       (Item : in out Invoice_Type; Value : Time_Type);
   procedure Set_Due_Date   (Item : in out Invoice_Type; Value : Time_Type);
   procedure Set_Supplier   (Item : in out Invoice_Type; Value : String);
   procedure Set_Amount     (Item : in out Invoice_Type; Value : Amount_Type);
   procedure Set_Info       (Item : in out Invoice_Type; Value : String);
   procedure Set_Allocatable (Item : in out Invoice_Type; Value : Boolean);

   package Invoice_Vectors renames Model.Invoices.Invoice_Vectors;

   type Invoice_List_Type is new Invoice_Vectors.Vector with null record;

   procedure Load (Item : in out Invoice_List_Type);
   procedure Load (Item : in out Invoice_List_Type; Building : Building_Type);
   procedure Load (Item : in out Invoice_List_Type; Building : Building_Record_Type);
   function Count (Item : Invoice_List_Type) return Natural;

private
   type Invoice_Type is new Object_Type with record
      Data : Invoice_Record_Type;
   end record;

   overriding function Stored_Id (Item : Invoice_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Invoice_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Invoice_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Invoice_Type; Key : Lifecycle_Key);
end IMO.Invoices;
