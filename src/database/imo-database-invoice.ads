with IMO.Model.Invoices; use IMO.Model.Invoices;

package IMO.Database.Invoice is
   procedure Save (Item : in out Invoice_Record_Type);
   function Get (Id : Id_Type) return Invoice_Record_Type;
   procedure Delete (Id : Id_Type);
   -- Called only within the source deletion transaction; do not commit here.
   procedure Unlink_Bank_Transaction (Id : Id_Type);
   function Get_List return Invoice_Vectors.Vector;
end IMO.Database.Invoice;
