with IMO.Database.Invoice;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Buildings;

package body IMO.Core.Invoices is

   procedure Save_Invoice (Item : in out Invoice_Record_Type) is
   begin
      Buildings.Require_Building (Item.Building_Id);
      if Ada.Strings.Fixed.Trim (To_String (Item.Number), Ada.Strings.Both) = "" then
         raise Data_Error with "Invoice number is required";
      end if;
      if Ada.Strings.Fixed.Trim (To_String (Item.Supplier), Ada.Strings.Both) = "" then
         raise Data_Error with "Invoice supplier is required";
      end if;
      if Item.Date = No_Time then
         raise Data_Error with "Invoice date is required";
      end if;
      if Item.Due_Date /= No_Time and then Item.Due_Date < Item.Date then
         raise Data_Error with "Invoice due date cannot precede invoice date";
      end if;
      if Item.Amount <= 0.0 then
         raise Data_Error with "Invoice amount must be positive";
      end if;
      if Item.Id /= No_Id and then Get_Invoice (Item.Id).Building_Id /= Item.Building_Id then
         raise Data_Error with "Invoice cannot be moved to another Building";
      end if;
      IMO.Database.Invoice.Save (Item);
   end Save_Invoice;

   function Get_Invoice (Id : Id_Type) return Invoice_Record_Type is
     (IMO.Database.Invoice.Get (Id));

   procedure Require_Invoice (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Invoice must be saved first";
      end if;
      if Get_Invoice (Id).Id /= Id then
         raise Data_Error with "Invalid Invoice identity";
      end if;
   end Require_Invoice;

   procedure Delete_Invoice (Id : Id_Type) is
   begin
      Require_Invoice (Id);
      IMO.Database.Invoice.Delete (Id);
   end Delete_Invoice;

   function Get_Invoice_List return Invoice_Vectors.Vector is
     (IMO.Database.Invoice.Get_List);

   function Get_Invoice_List_From_Building_Id
     (Building_Id : Id_Type) return Invoice_Vectors.Vector
   is
      Result : Invoice_Vectors.Vector;
   begin
      Buildings.Require_Building (Building_Id);
      for Invoice of Get_Invoice_List loop
         if Invoice.Building_Id = Building_Id then
            Result.Append (Invoice);
         end if;
      end loop;
      return Result;
   end Get_Invoice_List_From_Building_Id;
end IMO.Core.Invoices;
