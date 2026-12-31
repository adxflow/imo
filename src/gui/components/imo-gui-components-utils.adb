with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;

package body IMO.GUI.Components.Utils is
   function Text (Value : String) return Unbounded_String is (To_Unbounded_String (Value));

   function Image (Id : Id_Type) return String is
     (Ada.Strings.Fixed.Trim (Id_Type'Image (Id), Both));

   function Image (Value : Integer) return String is
     (Ada.Strings.Fixed.Trim (Integer'Image (Value), Both));
   function Date_Image (Value : Time_Type) return String is
   begin
      if Value = No_Time then
         return "";
      end if;
      declare
         S : constant String :=
           Ada.Calendar.Formatting.Image (Ada.Calendar.Time (Value));
      begin
         return (if S (12 .. 19) = "00:00:00" then S (1 .. 10) else S);
      end;
   end Date_Image;

   function Parse_Date
     (Value : String; Previous : Time_Type := No_Time) return Time_Type
   is
      S : constant String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      if S = Date_Image (Previous) then
         return Previous;
      elsif S = "" then
         return No_Time;
      elsif S'Length = 10 then
         return Time_Type (Ada.Calendar.Formatting.Value (S & " 00:00:00", Time_Zone => 0));
      elsif S'Length = 19 then
         return Time_Type (Ada.Calendar.Formatting.Value (S, Time_Zone => 0));
      else
         raise Constraint_Error with "Invalid date";
      end if;
   end Parse_Date;

   function Reading_Image (Value : Reading_Type) return String is
      S : String := Ada.Strings.Fixed.Trim (Reading_Type'Image (Value), Both);
   begin
      for C of S loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return S;
   end Reading_Image;

   function Parse_Reading (Value : String) return Reading_Type is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      for C of S loop
         if C = ',' then
            C := '.';
         end if;
      end loop;
      return Reading_Type'Value (S);
   end Parse_Reading;
   function Money_Image (Value : Amount_Type) return String is
      S : String := Ada.Strings.Fixed.Trim (Amount_Type'Image (Value), Both);
   begin
      for C of S loop
         if C = '.' then C := ','; end if;
      end loop;
      return S;
   end Money_Image;

   function Parse_Money (Value : String; Allow_Negative : Boolean := False)
      return Amount_Type
   is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
      First : Positive := S'First;
      Separator : Boolean := False;
      Fraction, Whole : Natural := 0;
   begin
      if Allow_Negative and then S'Length > 0 and then S (S'First) in '-' | '+' then
         First := First + 1;
      end if;
      for I in First .. S'Last loop
         if S (I) in '0' .. '9' then
            if Separator then Fraction := Fraction + 1;
            else Whole := Whole + 1;
            end if;
         elsif S (I) in '.' | ',' and then not Separator and then Whole > 0 then
            Separator := True;
            S (I) := '.';
         else
            raise Constraint_Error with "Invalid amount";
         end if;
      end loop;
      if Whole = 0 or else (Separator and then Fraction not in 1 .. 2) then
         raise Constraint_Error with "Invalid amount precision";
      end if;
      return Amount_Type'Value (S);
   end Parse_Money;

   function Parse_Calendar_Date (Value : String) return Time_Type is
      S : constant String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      if S = "" then return No_Time; end if;
      if S'Length /= 10 then raise Constraint_Error with "Invalid calendar date"; end if;
      return Parse_Date (S);
   end Parse_Calendar_Date;
end IMO.GUI.Components.Utils;
