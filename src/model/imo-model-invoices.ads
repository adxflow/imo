with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Invoices is
   subtype Amount_Type is IMO.Model.Types.Amount_Type;

   type Invoice_Record_Type is record
      Id          : Id_Type := No_Id;
      Building_Id : Id_Type := No_Id;
      Number      : Unbounded_String;
      Date        : Time_Type := No_Time;
      Due_Date    : Time_Type := No_Time;
      Supplier    : Unbounded_String;
      Amount      : Amount_Type := 0.0;
      Info        : Unbounded_String;
      Allocatable : Boolean := False;
      Bank_Transaction_Id : Id_Type := No_Id;
   end record;

   package Invoice_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Invoice_Record_Type);
end IMO.Model.Invoices;
