with Ada.Strings;
with Ada.Strings.Fixed;

package body IMO.Core.Metering is

   procedure Validate_Meter
     (Number : Unbounded_String;
      Installed_At, Removed_At : Time_Type) is
   begin
      if Ada.Strings.Fixed.Trim (To_String (Number), Ada.Strings.Both) = "" then
         raise Data_Error with "Meter number must not be empty";
      end if;
      if Installed_At = No_Time then
         raise Data_Error with "Installation date is required";
      end if;
      if Removed_At /= No_Time and then Removed_At < Installed_At then
         raise Data_Error with "Removal date precedes installation";
      end if;
   end Validate_Meter;

   procedure Validate_Reading (Date : Time_Type; Value : Reading_Type) is
   begin
      if Date = No_Time then
         raise Data_Error with "Reading date is required";
      end if;
      if Value < 0.0 then
         raise Data_Error with "Reading must not be negative";
      end if;
   end Validate_Reading;

   function Contains_Date
     (Installed_At, Removed_At, Date : Time_Type) return Boolean is
     (Date >= Installed_At
      and then (Removed_At = No_Time or else Date <= Removed_At));

end IMO.Core.Metering;
