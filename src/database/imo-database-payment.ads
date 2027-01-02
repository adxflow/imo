with IMO.Model.Payments; use IMO.Model.Payments;

package IMO.Database.Payment is
   procedure Save (Item : in out Payment_Record_Type);
   function Get (Id : Id_Type) return Payment_Record_Type;
   procedure Delete (Id : Id_Type);
   procedure Insert_Assignments (Items : Payment_Vectors.Vector; Inserted, Skipped : out Natural);
   procedure Delete_Batch (Items : Payment_Vectors.Vector);
   -- Called exclusively by the bank snapshot deletion transaction. The
   -- payment itself and every other field remain unchanged.
   procedure Unlink_Bank_Transaction (Id : Id_Type);
   function Get_List return Payment_Vectors.Vector;
end IMO.Database.Payment;
