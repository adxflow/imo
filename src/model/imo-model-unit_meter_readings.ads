with Ada.Containers.Vectors;
with IMO.Model.Types; use IMO.Model.Types;

package IMO.Model.Unit_Meter_Readings is
   type Unit_Meter_Reading_Record_Type is record
      Id            : Id_Type := No_Id;
      Unit_Meter_Id : Id_Type := No_Id;
      Date          : Time_Type := No_Time;
      Value         : Reading_Type := 0.0;
   end record;

   package Unit_Meter_Reading_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Unit_Meter_Reading_Record_Type);
end IMO.Model.Unit_Meter_Readings;
