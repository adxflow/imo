with Ada.Calendar;
with Ada.Calendar.Formatting;

package IMO.Model.Types is
   type Id_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;
   No_Id : constant Id_Type := 0;

   type Area_Type is delta 0.01 digits 12;
   type Reading_Type is delta 0.000_1 digits 18;

   type Time_Type is new Ada.Calendar.Time;
   No_Time : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("1901-01-01 00:00:00", Time_Zone => 0));
end IMO.Model.Types;
