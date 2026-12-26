with Ada.Containers.Vectors;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Building_Meter_Readings is
   type Building_Meter_Reading_Record_Type is record
      Id                : Id_Type := No_Id;
      Building_Meter_Id : Id_Type := No_Id;
      Date              : Time_Type := No_Time;
      Value             : Reading_Type := 0.0;
   end record;

   package Building_Meter_Reading_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Building_Meter_Reading_Record_Type);
end IMO.Model.Building_Meter_Readings;
