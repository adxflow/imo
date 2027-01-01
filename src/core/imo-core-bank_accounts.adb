with IMO.Model.Types; use IMO.Model.Types;
with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Database.Bank_Account;
with IMO.Database.Bank_Transaction;

package body IMO.Core.Bank_Accounts is

   function Normalize_Account (Value : String) return String is
      Result : Unbounded_String;
   begin
      for Ch of Value loop
         if Ch /= ' ' then
            Append (Result, To_Upper (Ch));
         end if;
      end loop;
      return To_String (Result);
   end Normalize_Account;

   function Valid_IBAN (Value : String) return Boolean is
      Remainder : Natural := 0;
   begin
      if Value'Length not in 15 .. 34 then
         return False;
      end if;
      if Value (Value'First) not in 'A' .. 'Z'
        or else Value (Value'First + 1) not in 'A' .. 'Z'
        or else Value (Value'First + 2) not in '0' .. '9'
        or else Value (Value'First + 3) not in '0' .. '9'
      then
         return False;
      end if;
      for Offset in Natural range 0 .. Value'Length - 1 loop
         declare
            Ch : constant Character := Value (Value'First + (Offset + 4) mod Value'Length);
         begin
            case Ch is
               when '0' .. '9' =>
                  Remainder := (Remainder * 10 + Character'Pos (Ch) - Character'Pos ('0')) mod 97;
               when 'A' .. 'Z' =>
                  Remainder := (Remainder * 100 + Character'Pos (Ch) - Character'Pos ('A') + 10) mod 97;
               when others => return False;
            end case;
         end;
      end loop;
      return Remainder = 1;
   end Valid_IBAN;

   procedure Save_Bank_Account (Item : in out Bank_Account_Record_Type) is
      Saved : Bank_Account_Record_Type := Item;
   begin
      Validate_Name (Saved.Name);
      Saved.IBAN := To_Unbounded_String (Normalize_Account (To_String (Saved.IBAN)));
      Saved.BIC := To_Unbounded_String (Normalize_Account (To_String (Saved.BIC)));
      Saved.Currency := To_Unbounded_String (Normalize_Account (To_String (Saved.Currency)));
      if not Valid_IBAN (To_String (Saved.IBAN)) then
         raise Data_Error with "Ungültige IBAN";
      end if;
      if Length (Saved.Currency) /= 3 then
         raise Data_Error with "Währung muss aus drei Buchstaben bestehen";
      end if;
      for Ch of To_String (Saved.Currency) loop
         if Ch not in 'A' .. 'Z' then
            raise Data_Error with "Ungültige Währung";
         end if;
      end loop;
      for Other of Get_Bank_Account_List loop
         if Other.Id /= Saved.Id and then Other.IBAN = Saved.IBAN then
            raise Data_Error with "IBAN bereits vorhanden";
         end if;
      end loop;
      if Saved.Id /= No_Id then
         declare
            Previous : constant Bank_Account_Record_Type := Get_Bank_Account (Saved.Id);
         begin
            if Previous.IBAN /= Saved.IBAN or else Previous.Currency /= Saved.Currency then
               for Tx of IMO.Database.Bank_Transaction.Get_List loop
                  if Tx.Bank_Account_Id = Saved.Id then
                     raise Data_Error with "IBAN und Währung eines Kontos mit Umsätzen sind unveränderlich";
                  end if;
               end loop;
            end if;
         end;
      end if;
      IMO.Database.Bank_Account.Save (Saved);
      Item := Saved;
   end Save_Bank_Account;

   function Get_Bank_Account (Id : Id_Type) return Bank_Account_Record_Type is
     (IMO.Database.Bank_Account.Get (Id));

   procedure Require_Bank_Account (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Bankkonto muss zuerst gespeichert werden";
      end if;
      if Get_Bank_Account (Id).Id /= Id then
         raise Data_Error with "Invalid Bank_Account identity";
      end if;
   end Require_Bank_Account;

   procedure Delete_Bank_Account (Id : Id_Type) is
   begin
      Require_Bank_Account (Id);
      for Tx of IMO.Database.Bank_Transaction.Get_List loop
         if Tx.Bank_Account_Id = Id then
            raise Data_Error with "Bankkonto enthält noch Kontoumsätze";
         end if;
      end loop;
      IMO.Database.Bank_Account.Delete (Id);
   end Delete_Bank_Account;

   function Get_Bank_Account_List return Bank_Account_Vectors.Vector is
     (IMO.Database.Bank_Account.Get_List);
end IMO.Core.Bank_Accounts;
