with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Building_Meters is
   type Building_Meter_Record_Type is record
      Id           : Id_Type := No_Id;
      Building_Id  : Id_Type := No_Id;
      Metertype_Id : Id_Type := No_Id;
      Number       : Unbounded_String;
      Installed_At : Time_Type := No_Time;
      Removed_At   : Time_Type := No_Time;
      Info         : Unbounded_String;
   end record;

   package Building_Meter_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Building_Meter_Record_Type);
end IMO.Model.Building_Meters;
