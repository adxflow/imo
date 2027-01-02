with IMO.Model.Invoices; use IMO.Model.Invoices;

package IMO.Core.Invoices is
   function New_From_Bank_Transaction (Building_Id, Transaction_Id : Id_Type)
     return Invoice_Record_Type;
   procedure Save_Invoice (Item : in out Invoice_Record_Type);
   function Get_Invoice (Id : Id_Type) return Invoice_Record_Type;
   procedure Delete_Invoice (Id : Id_Type);
   function Get_Invoice_List return Invoice_Vectors.Vector;
   function Get_Invoice_List_From_Building_Id
     (Building_Id : Id_Type) return Invoice_Vectors.Vector;
   procedure Require_Invoice (Id : Id_Type);
end IMO.Core.Invoices;
