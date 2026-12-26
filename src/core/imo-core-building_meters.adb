with Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Core.Buildings;
with IMO.Core.Metertypes;
with IMO.Model.Building_Meter_Readings; use IMO.Model.Building_Meter_Readings;

package body IMO.Core.Building_Meters is

   procedure Save_Building_Meter (Item : in out Building_Meter_Record_Type) is
   begin
      Buildings.Require_Building (Item.Building_Id);
      Metertypes.Require_Metertype (Item.Metertype_Id);
      if Ada.Strings.Fixed.Trim (To_String (Item.Number), Ada.Strings.Both) = "" then
         raise Data_Error with "Meter number must not be empty";
      end if;
      if Item.Installed_At = No_Time then
         raise Data_Error with "Installation date is required";
      end if;
      if Item.Removed_At /= No_Time and then Item.Removed_At < Item.Installed_At then
         raise Data_Error with "Removal date precedes installation";
      end if;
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
         for Reading of Driver.all.Get_Building_Meter_Reading_List loop
            if Reading.Building_Meter_Id = Item.Id and then
              (Reading.Date < Item.Installed_At or else
               (Item.Removed_At /= No_Time and then Reading.Date > Item.Removed_At))
            then
               raise Data_Error with "Meter dates would exclude existing readings";
            end if;
         end loop;
      end if;
      Driver.all.Save_Building_Meter (Item);
   end Save_Building_Meter;

   function Get_Building_Meter (Id : Id_Type) return Building_Meter_Record_Type is
     (Driver.all.Get_Building_Meter (Id));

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
      for Child of Driver.all.Get_Building_Meter_Reading_List loop
         if Child.Building_Meter_Id = Id then
            raise Data_Error with "Building_Meter still has dependent Building_Meter_Readings";
         end if;
      end loop;
      Driver.all.Delete_Building_Meter (Id);
   end Delete_Building_Meter;

   function Get_Building_Meter_List return Building_Meter_Vectors.Vector is
     (Driver.all.Get_Building_Meter_List);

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
