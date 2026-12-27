with Ada.Calendar;
with Ada.Calendar.Formatting;
with IMO_Identity;

package IMO.Model.Types is
   subtype Id_Type is IMO_Identity.Id_Type;
   No_Id : constant Id_Type := IMO_Identity.No_Id;

   -- Preserve existing IMO.Types clients, including use-visible operators.
   function "=" (Left, Right : Id_Type) return Boolean
     renames IMO_Identity."=";
   function "<" (Left, Right : Id_Type) return Boolean
     renames IMO_Identity."<";
   function "<=" (Left, Right : Id_Type) return Boolean
     renames IMO_Identity."<=";
   function ">" (Left, Right : Id_Type) return Boolean
     renames IMO_Identity.">";
   function ">=" (Left, Right : Id_Type) return Boolean
     renames IMO_Identity.">=";
   function "+" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."+";
   function "-" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."-";
   function "*" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."*";
   function "/" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."/";
   function "mod" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."mod";
   function "rem" (Left, Right : Id_Type) return Id_Type
     renames IMO_Identity."rem";
   function "**" (Left : Id_Type; Right : Natural) return Id_Type
     renames IMO_Identity."**";
   function "+" (Right : Id_Type) return Id_Type
     renames IMO_Identity."+";
   function "-" (Right : Id_Type) return Id_Type
     renames IMO_Identity."-";
   function "abs" (Right : Id_Type) return Id_Type
     renames IMO_Identity."abs";

   type Area_Type is delta 0.01 digits 12;
   type Amount_Type is delta 0.01 digits 18;
   type Reading_Type is delta 0.000_1 digits 18;

   type Time_Type is new Ada.Calendar.Time;
   No_Time : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("1901-01-01 00:00:00", Time_Zone => 0));
end IMO.Model.Types;
