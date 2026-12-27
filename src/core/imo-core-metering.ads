with IMO.Model.Types; use IMO.Model.Types;

package IMO.Core.Metering is
   procedure Validate_Meter
     (Number : Unbounded_String;
      Installed_At, Removed_At : Time_Type);

   procedure Validate_Reading (Date : Time_Type; Value : Reading_Type);

   function Contains_Date
     (Installed_At, Removed_At, Date : Time_Type) return Boolean;
end IMO.Core.Metering;
