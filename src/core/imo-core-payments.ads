with IMO.Model.Payments; use IMO.Model.Payments;

package IMO.Core.Payments is
   procedure Assign_Bank_Transactions (Result : out Assignment_Result_Type);
   procedure Save_Payment (Item : in out Payment_Record_Type);
   function Get_Payment (Id : Id_Type) return Payment_Record_Type;
   procedure Delete_Payment (Id : Id_Type);
   procedure Delete_Payments (Items : Payment_Vectors.Vector);
   function Get_Payment_List return Payment_Vectors.Vector;
   function Get_Payment_List_From_Lease_Id (Lease_Id : Id_Type) return Payment_Vectors.Vector;
   procedure Require_Payment (Id : Id_Type);
end IMO.Core.Payments;
