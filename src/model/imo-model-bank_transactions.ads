with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Bank_Transactions is
   type Bank_Transaction_Record_Type is record
      Id                       : Id_Type := No_Id;
      Bank_Account_Id          : Id_Type := No_Id;
      Booking_Date             : Time_Type := No_Time;
      Value_Date               : Time_Type := No_Time;
      Booking_Text             : Unbounded_String;
      Purpose                  : Unbounded_String;
      Creditor_Id              : Unbounded_String;
      Mandate_Reference        : Unbounded_String;
      End_To_End_Reference     : Unbounded_String;
      Counterparty_Name        : Unbounded_String;
      Counterparty_IBAN        : Unbounded_String;
      Counterparty_BIC         : Unbounded_String;
      Amount                   : Amount_Type := 0.0;
      Currency                 : Unbounded_String := To_Unbounded_String ("EUR");
      Booked                   : Boolean := True;
   end record;

   package Bank_Transaction_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Bank_Transaction_Record_Type);
end IMO.Model.Bank_Transactions;
