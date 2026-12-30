with IMO.Model.Payments; use IMO.Model.Payments;

package IMO.Database.Payment is
   procedure Save (Item : in out Payment_Record_Type);
   function Get (Id : Id_Type) return Payment_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Payment_Vectors.Vector;
end IMO.Database.Payment;
