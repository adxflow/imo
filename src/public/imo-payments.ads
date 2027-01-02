with IMO.Types; use IMO.Types;
with IMO.Model.Payments; use IMO.Model.Payments;
with IMO.Leases; use IMO.Leases;
with IMO.Bank_Transactions;

package IMO.Payments is
   subtype Payment_Record_Type is Model.Payments.Payment_Record_Type;

   function "=" (Left, Right : Payment_Record_Type) return Boolean
     renames Model.Payments."=";

   subtype Assignment_Result_Type is Model.Payments.Assignment_Result_Type;

   -- Create payments from uniquely matched, booked EUR income. Existing
   -- manual payments with matching lease/month/amount are not duplicated.
   procedure Assign_Bank_Transactions (Result : out Assignment_Result_Type);

   type Payment_Type is new Object_Type with private;

   procedure Create (Item : in out Payment_Type; Lease : Lease_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   -- Suggest a lease only when the source IBAN identifies exactly one
   -- lease active on the booking day. An explicit selection is still allowed.
   function Suggested_Lease_Id (Transaction : IMO.Bank_Transactions.Bank_Transaction_Type)
     return Id_Type;

   -- Prepare an unsaved linked payment from a saved, unassigned EUR income.
   procedure Create (Item : in out Payment_Type; Lease : Lease_Type;
                     Transaction : IMO.Bank_Transactions.Bank_Transaction_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Object_Type'Class (Item)) = No_Id;

   function Get_Bank_Transaction_Id (Item : Payment_Type) return Id_Type;
   function Get_Lease_Id         (Item : Payment_Type) return Id_Type;
   function Get_Date             (Item : Payment_Type) return Time_Type;
   function Get_Amount           (Item : Payment_Type) return Amount_Type;
   function Get_Reference        (Item : Payment_Type) return String;
   function Get_Info             (Item : Payment_Type) return String;

   procedure Set_Date             (Item : in out Payment_Type; Value : Time_Type);
   procedure Set_Amount           (Item : in out Payment_Type; Value : Amount_Type);
   procedure Set_Reference        (Item : in out Payment_Type; Value : String);
   procedure Set_Info             (Item : in out Payment_Type; Value : String);

   package Payment_Vectors renames Model.Payments.Payment_Vectors;

   type Payment_List_Type is new Payment_Vectors.Vector with null record;

   -- Explicitly delete exactly these saved payments in one transaction.
   -- Reject missing, duplicate or changed records; leave the snapshot and
   -- originating bank transactions unchanged. Clear remains local only.
   procedure Delete_Payments (Items : Payment_List_Type);

   procedure Load (Item : in out Payment_List_Type);
   procedure Load (Item : in out Payment_List_Type; Lease : Lease_Type);
   procedure Load (Item : in out Payment_List_Type; Lease : Lease_Record_Type);
   function Count (Item : Payment_List_Type) return Natural;

private
   type Payment_Type is new Object_Type with record
      Data : Payment_Record_Type;
   end record;

   overriding function Stored_Id (Item : Payment_Type; Key : Lifecycle_Key) return Id_Type;
   overriding procedure Do_Open (Item : in out Payment_Type; Id : Id_Type; Key : Lifecycle_Key);
   overriding procedure Do_Save (Item : in out Payment_Type; Key : Lifecycle_Key);
   overriding procedure Do_Delete (Item : in out Payment_Type; Key : Lifecycle_Key);
end IMO.Payments;
