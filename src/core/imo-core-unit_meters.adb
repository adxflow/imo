with Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Core.Units;
with IMO.Core.Metertypes;
with IMO.Model.Unit_Meter_Readings; use IMO.Model.Unit_Meter_Readings;

package body IMO.Core.Unit_Meters is

   procedure Save_Unit_Meter (Item : in out Unit_Meter_Record_Type) is
   begin
      Units.Require_Unit (Item.Unit_Id);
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
            Previous : constant Unit_Meter_Record_Type := Get_Unit_Meter (Item.Id);
         begin
            if Previous.Unit_Id /= Item.Unit_Id or else
              Previous.Metertype_Id /= Item.Metertype_Id
            then
               raise Data_Error with "Meter assignment and type cannot be changed";
            end if;
         end;
         for Reading of Driver.all.Get_Unit_Meter_Reading_List loop
            if Reading.Unit_Meter_Id = Item.Id and then
              (Reading.Date < Item.Installed_At or else
               (Item.Removed_At /= No_Time and then Reading.Date > Item.Removed_At))
            then
               raise Data_Error with "Meter dates would exclude existing readings";
            end if;
         end loop;
      end if;
      Driver.all.Save_Unit_Meter (Item);
   end Save_Unit_Meter;

   function Get_Unit_Meter (Id : Id_Type) return Unit_Meter_Record_Type is
     (Driver.all.Get_Unit_Meter (Id));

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
      for Child of Driver.all.Get_Unit_Meter_Reading_List loop
         if Child.Unit_Meter_Id = Id then
            raise Data_Error with "Unit_Meter still has dependent Unit_Meter_Readings";
         end if;
      end loop;
      Driver.all.Delete_Unit_Meter (Id);
   end Delete_Unit_Meter;

   function Get_Unit_Meter_List return Unit_Meter_Vectors.Vector is
     (Driver.all.Get_Unit_Meter_List);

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
