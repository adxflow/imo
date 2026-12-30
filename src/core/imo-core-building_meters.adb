with IMO.Database.Building_Meter_Reading;
with IMO.Database.Building_Meter;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Metering;
with IMO.Core.Buildings;
with IMO.Core.Metertypes;

package body IMO.Core.Building_Meters is

   procedure Save_Building_Meter (Item : in out Building_Meter_Record_Type) is
   begin
      Buildings.Require_Building (Item.Building_Id);
      Metertypes.Require_Metertype (Item.Metertype_Id);
      Metering.Validate_Meter (Item.Number, Item.Installed_At, Item.Removed_At);
      if Item.Id /= No_Id then
         declare
            Previous : constant Building_Meter_Record_Type := Get_Building_Meter (Item.Id);
         begin
            if Previous.Building_Id /= Item.Building_Id or else
              Previous.Metertype_Id /= Item.Metertype_Id
            then
               raise Data_Error with "Meter assignment and type cannot be changed";
            end if;
         end;
         for Reading of IMO.Database.Building_Meter_Reading.Get_List loop
            if Reading.Building_Meter_Id = Item.Id and then
              not Metering.Contains_Date (Item.Installed_At, Item.Removed_At, Reading.Date)
            then
               raise Data_Error with "Meter dates would exclude existing readings";
            end if;
         end loop;
      end if;
      IMO.Database.Building_Meter.Save (Item);
   end Save_Building_Meter;

   function Get_Building_Meter (Id : Id_Type) return Building_Meter_Record_Type is
     (IMO.Database.Building_Meter.Get (Id));

   procedure Require_Building_Meter (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Building_Meter must be saved first";
      end if;
      if Get_Building_Meter (Id).Id /= Id then
         raise Data_Error with "Invalid Building_Meter identity";
      end if;
   end Require_Building_Meter;

   procedure Delete_Building_Meter (Id : Id_Type) is
   begin
      Require_Building_Meter (Id);
      for Child of IMO.Database.Building_Meter_Reading.Get_List loop
         if Child.Building_Meter_Id = Id then
            raise Data_Error with "Building_Meter still has dependent Building_Meter_Readings";
         end if;
      end loop;
      IMO.Database.Building_Meter.Delete (Id);
   end Delete_Building_Meter;

   function Get_Building_Meter_List return Building_Meter_Vectors.Vector is
     (IMO.Database.Building_Meter.Get_List);

   function Get_Building_Meter_List_From_Building_Id
     (Building_Id : Id_Type) return Building_Meter_Vectors.Vector
   is
      Result : Building_Meter_Vectors.Vector;
   begin
      Buildings.Require_Building (Building_Id);
      for Item of Get_Building_Meter_List loop
         if Item.Building_Id = Building_Id then
            Result.Append (Item);
         end if;
      end loop;
      return Result;
   end Get_Building_Meter_List_From_Building_Id;
end IMO.Core.Building_Meters;
