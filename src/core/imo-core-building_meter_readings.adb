with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Building_Meters;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;

package body IMO.Core.Building_Meter_Readings is

   procedure Save_Building_Meter_Reading (Item : in out Building_Meter_Reading_Record_Type) is
   begin
      Building_Meters.Require_Building_Meter (Item.Building_Meter_Id);
      if Item.Date = No_Time then
         raise Data_Error with "Reading date is required";
      end if;
      if Item.Value < 0.0 then
         raise Data_Error with "Reading must not be negative";
      end if;
      declare
         Meter : constant Building_Meter_Record_Type := Building_Meters.Get_Building_Meter (Item.Building_Meter_Id);
      begin
         if Item.Date < Meter.Installed_At or else
           (Meter.Removed_At /= No_Time and then Item.Date > Meter.Removed_At)
         then
            raise Data_Error with "Reading date is outside the meter installation period";
         end if;
      end;
      if Item.Id /= No_Id and then Get_Building_Meter_Reading (Item.Id).Building_Meter_Id /= Item.Building_Meter_Id then
         raise Data_Error with "Reading cannot be moved to another meter";
      end if;
      for Reading of Get_Building_Meter_Reading_List loop
         if Reading.Id /= Item.Id and then Reading.Building_Meter_Id = Item.Building_Meter_Id
           and then Reading.Date = Item.Date
         then
            raise Data_Error with "A reading already exists for this meter and date";
         end if;
      end loop;
      Driver.all.Save_Building_Meter_Reading (Item);
   end Save_Building_Meter_Reading;

   function Get_Building_Meter_Reading (Id : Id_Type) return Building_Meter_Reading_Record_Type is
     (Driver.all.Get_Building_Meter_Reading (Id));

   procedure Delete_Building_Meter_Reading (Id : Id_Type) is
   begin
      Driver.all.Delete_Building_Meter_Reading (Id);
   end Delete_Building_Meter_Reading;

   function Get_Building_Meter_Reading_List return Building_Meter_Reading_Vectors.Vector is
     (Driver.all.Get_Building_Meter_Reading_List);

   function Get_Building_Meter_Reading_List_From_Building_Meter_Id
     (Building_Meter_Id : Id_Type) return Building_Meter_Reading_Vectors.Vector
   is
      Result : Building_Meter_Reading_Vectors.Vector;
   begin
      Building_Meters.Require_Building_Meter (Building_Meter_Id);
      for Item of Get_Building_Meter_Reading_List loop
         if Item.Building_Meter_Id = Building_Meter_Id then
            Result.Append (Item);
         end if;
      end loop;
      return Result;
   end Get_Building_Meter_Reading_List_From_Building_Meter_Id;
end IMO.Core.Building_Meter_Readings;
