with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package IMO.Model.Bank_Accounts is
   type Bank_Account_Record_Type is record
      Id                       : Id_Type := No_Id;
      Name                     : Unbounded_String;
      Bank_Name                : Unbounded_String;
      Account_Holder           : Unbounded_String;
      IBAN                     : Unbounded_String;
      BIC                      : Unbounded_String;
      Currency                 : Unbounded_String := To_Unbounded_String ("EUR");
      Info                     : Unbounded_String;
   end record;

   package Bank_Account_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Bank_Account_Record_Type);
end IMO.Model.Bank_Accounts;
