with Ada.Characters.Latin_1;

package body NAT.Web is
   function Valid_Header_Name (Name : String) return Boolean is
   begin
      if Name'Length = 0 then return False; end if;
      for C of Name loop
         if C not in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' |
           '!' | '#' | '$' | '%' | '&' | ''' | '*' | '+' | '-' | '.' |
           '^' | '_' | '`' | '|' | '~'
         then return False; end if;
      end loop;
      return True;
   end Valid_Header_Name;

   function Valid_Header_Value (Value : String) return Boolean is
   begin
      for C of Value loop
         if (Character'Pos (C) < 32 and then C /= Ada.Characters.Latin_1.HT)
           or else Character'Pos (C) = 127
         then return False; end if;
      end loop;
      return True;
   end Valid_Header_Value;

   function Value_Of (Data : String_Maps.Map; Name : String) return String is
   begin
      if Data.Contains (Name) then return Data.Element (Name); end if;
      return "";
   end Value_Of;
end NAT.Web;
