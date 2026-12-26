with Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;

package body IMO.Core.Metertypes is

   procedure Save_Metertype (Item : in out Metertype_Record_Type) is
   begin
      Validate_Name (Item.Name);
      if Ada.Strings.Fixed.Trim (To_String (Item.Unit), Ada.Strings.Both) = "" then
         raise Data_Error with "Measurement unit must not be empty";
      end if;
      if Item.Id /= No_Id and then Get_Metertype (Item.Id).Unit /= Item.Unit then
         for Meter of Driver.all.Get_Building_Meter_List loop
            if Meter.Metertype_Id = Item.Id then
               raise Data_Error with "Measurement unit of a used Metertype cannot be changed";
            end if;
         end loop;
         for Meter of Driver.all.Get_Unit_Meter_List loop
            if Meter.Metertype_Id = Item.Id then
               raise Data_Error with "Measurement unit of a used Metertype cannot be changed";
            end if;
         end loop;
      end if;
      Driver.all.Save_Metertype (Item);
   end Save_Metertype;

   function Get_Metertype (Id : Id_Type) return Metertype_Record_Type is
     (Driver.all.Get_Metertype (Id));

   procedure Require_Metertype (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Metertype must be saved first";
      end if;
      if Get_Metertype (Id).Id /= Id then
         raise Data_Error with "Invalid Metertype identity";
      end if;
   end Require_Metertype;

   procedure Delete_Metertype (Id : Id_Type) is
   begin
      Require_Metertype (Id);
      for Child of Driver.all.Get_Building_Meter_List loop
         if Child.Metertype_Id = Id then
            raise Data_Error with "Metertype still has dependent Building_Meters";
         end if;
      end loop;
      for Child of Driver.all.Get_Unit_Meter_List loop
         if Child.Metertype_Id = Id then
            raise Data_Error with "Metertype still has dependent Unit_Meters";
         end if;
      end loop;
      Driver.all.Delete_Metertype (Id);
   end Delete_Metertype;

   function Get_Metertype_List return Metertype_Vectors.Vector is
     (Driver.all.Get_Metertype_List);
end IMO.Core.Metertypes;
