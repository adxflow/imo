with IMO.Database.Unit_Meter_Reading;
with IMO.Database.Unit_Meter;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Metering;
with IMO.Core.Units;
with IMO.Core.Metertypes;

package body IMO.Core.Unit_Meters is

   procedure Save_Unit_Meter (Item : in out Unit_Meter_Record_Type) is
   begin
      Units.Require_Unit (Item.Unit_Id);
      Metertypes.Require_Metertype (Item.Metertype_Id);
      Metering.Validate_Meter (Item.Number, Item.Installed_At, Item.Removed_At);
      if Item.Id /= No_Id then
         declare
            Previous : constant Unit_Meter_Record_Type := Get_Unit_Meter (Item.Id);
         begin
            if Previous.Unit_Id /= Item.Unit_Id or else
              Previous.Metertype_Id /= Item.Metertype_Id
            then
               raise Data_Error with "Meter assignment and type cannot be changed";
            end if;
         end;
         for Reading of IMO.Database.Unit_Meter_Reading.Get_List loop
            if Reading.Unit_Meter_Id = Item.Id and then
              not Metering.Contains_Date (Item.Installed_At, Item.Removed_At, Reading.Date)
            then
               raise Data_Error with "Meter dates would exclude existing readings";
            end if;
         end loop;
      end if;
      IMO.Database.Unit_Meter.Save (Item);
   end Save_Unit_Meter;

   function Get_Unit_Meter (Id : Id_Type) return Unit_Meter_Record_Type is
     (IMO.Database.Unit_Meter.Get (Id));

   procedure Require_Unit_Meter (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Unit_Meter must be saved first";
      end if;
      if Get_Unit_Meter (Id).Id /= Id then
         raise Data_Error with "Invalid Unit_Meter identity";
      end if;
   end Require_Unit_Meter;

   procedure Delete_Unit_Meter (Id : Id_Type) is
   begin
      Require_Unit_Meter (Id);
      for Child of IMO.Database.Unit_Meter_Reading.Get_List loop
         if Child.Unit_Meter_Id = Id then
            raise Data_Error with "Unit_Meter still has dependent Unit_Meter_Readings";
         end if;
      end loop;
      IMO.Database.Unit_Meter.Delete (Id);
   end Delete_Unit_Meter;

   function Get_Unit_Meter_List return Unit_Meter_Vectors.Vector is
     (IMO.Database.Unit_Meter.Get_List);

   function Get_Unit_Meter_List_From_Unit_Id
     (Unit_Id : Id_Type) return Unit_Meter_Vectors.Vector
   is
      Result : Unit_Meter_Vectors.Vector;
   begin
      Units.Require_Unit (Unit_Id);
      for Item of Get_Unit_Meter_List loop
         if Item.Unit_Id = Unit_Id then
            Result.Append (Item);
         end if;
      end loop;
      return Result;
   end Get_Unit_Meter_List_From_Unit_Id;
end IMO.Core.Unit_Meters;
