with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Unit_Meters;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;

package body IMO.Core.Unit_Meter_Readings is

   procedure Save_Unit_Meter_Reading (Item : in out Unit_Meter_Reading_Record_Type) is
   begin
      Unit_Meters.Require_Unit_Meter (Item.Unit_Meter_Id);
      if Item.Date = No_Time then
         raise Data_Error with "Reading date is required";
      end if;
      if Item.Value < 0.0 then
         raise Data_Error with "Reading must not be negative";
      end if;
      declare
         Meter : constant Unit_Meter_Record_Type := Unit_Meters.Get_Unit_Meter (Item.Unit_Meter_Id);
      begin
         if Item.Date < Meter.Installed_At or else
           (Meter.Removed_At /= No_Time and then Item.Date > Meter.Removed_At)
         then
            raise Data_Error with "Reading date is outside the meter installation period";
         end if;
      end;
      if Item.Id /= No_Id and then Get_Unit_Meter_Reading (Item.Id).Unit_Meter_Id /= Item.Unit_Meter_Id then
         raise Data_Error with "Reading cannot be moved to another meter";
      end if;
      for Reading of Get_Unit_Meter_Reading_List loop
         if Reading.Id /= Item.Id and then Reading.Unit_Meter_Id = Item.Unit_Meter_Id
           and then Reading.Date = Item.Date
         then
            raise Data_Error with "A reading already exists for this meter and date";
         end if;
      end loop;
      Driver.all.Save_Unit_Meter_Reading (Item);
   end Save_Unit_Meter_Reading;

   function Get_Unit_Meter_Reading (Id : Id_Type) return Unit_Meter_Reading_Record_Type is
     (Driver.all.Get_Unit_Meter_Reading (Id));

   procedure Delete_Unit_Meter_Reading (Id : Id_Type) is
   begin
      Driver.all.Delete_Unit_Meter_Reading (Id);
   end Delete_Unit_Meter_Reading;

   function Get_Unit_Meter_Reading_List return Unit_Meter_Reading_Vectors.Vector is
     (Driver.all.Get_Unit_Meter_Reading_List);

   function Get_Unit_Meter_Reading_List_From_Unit_Meter_Id
     (Unit_Meter_Id : Id_Type) return Unit_Meter_Reading_Vectors.Vector
   is
      Result : Unit_Meter_Reading_Vectors.Vector;
   begin
      Unit_Meters.Require_Unit_Meter (Unit_Meter_Id);
      for Item of Get_Unit_Meter_Reading_List loop
         if Item.Unit_Meter_Id = Unit_Meter_Id then
            Result.Append (Item);
         end if;
      end loop;
      return Result;
   end Get_Unit_Meter_Reading_List_From_Unit_Meter_Id;
end IMO.Core.Unit_Meter_Readings;
