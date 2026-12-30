with IMO.Database.Unit_Meter_Reading;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Metering;
with IMO.Core.Unit_Meters;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;

package body IMO.Core.Unit_Meter_Readings is

   procedure Save_Unit_Meter_Reading (Item : in out Unit_Meter_Reading_Record_Type) is
   begin
      Unit_Meters.Require_Unit_Meter (Item.Unit_Meter_Id);
      Metering.Validate_Reading (Item.Date, Item.Value);
      declare
         Meter : constant Unit_Meter_Record_Type := Unit_Meters.Get_Unit_Meter (Item.Unit_Meter_Id);
      begin
         if not Metering.Contains_Date (Meter.Installed_At, Meter.Removed_At, Item.Date) then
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
      IMO.Database.Unit_Meter_Reading.Save (Item);
   end Save_Unit_Meter_Reading;

   function Get_Unit_Meter_Reading (Id : Id_Type) return Unit_Meter_Reading_Record_Type is
     (IMO.Database.Unit_Meter_Reading.Get (Id));

   procedure Delete_Unit_Meter_Reading (Id : Id_Type) is
   begin
      IMO.Database.Unit_Meter_Reading.Delete (Id);
   end Delete_Unit_Meter_Reading;

   function Get_Unit_Meter_Reading_List return Unit_Meter_Reading_Vectors.Vector is
     (IMO.Database.Unit_Meter_Reading.Get_List);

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
