with IMO.Database.Building;
with IMO.Database.Unit;
with IMO.Database.Building_Meter;
with IMO.Database.Invoice;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Properties;
with IMO.Model.Units; use IMO.Model.Units;

package body IMO.Core.Buildings is

   procedure Save_Building (Item : in out Building_Record_Type) is
   begin
      Properties.Require_Property (Item.Property_Id);
      Validate_Name (Item.Name);
      if Item.Id /= No_Id and then Get_Building (Item.Id).Property_Id /= Item.Property_Id then
         raise Data_Error with "Building cannot be moved to another Property";
      end if;
      IMO.Database.Building.Save (Item);
   end Save_Building;

   function Get_Building (Id : Id_Type) return Building_Record_Type is
     (IMO.Database.Building.Get (Id));

   procedure Require_Building (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Building must be saved first";
      end if;
      if Get_Building (Id).Id /= Id then
         raise Data_Error with "Invalid Building identity";
      end if;
   end Require_Building;

   procedure Delete_Building (Id : Id_Type) is
   begin
      Require_Building (Id);
      declare
         Children : constant Unit_Vectors.Vector := IMO.Database.Unit.Get_List;
      begin
         for Unit of Children loop
            if Unit.Building_Id = Id then
               raise Data_Error with "Building still contains Units";
            end if;
         end loop;
      end;
      for Meter of IMO.Database.Building_Meter.Get_List loop
         if Meter.Building_Id = Id then
            raise Data_Error with "Building still contains meters";
         end if;
      end loop;
      for Invoice of IMO.Database.Invoice.Get_List loop
         if Invoice.Building_Id = Id then
            raise Data_Error with "Building still contains invoices";
         end if;
      end loop;
      IMO.Database.Building.Delete (Id);
   end Delete_Building;

   function Get_Building_List return Building_Vectors.Vector is (IMO.Database.Building.Get_List);

   function Get_Building_List_From_Property_Id
     (Property_Id : Id_Type) return Building_Vectors.Vector
   is
      Result : Building_Vectors.Vector;
   begin
      Properties.Require_Property (Property_Id);
      for Building of Get_Building_List loop
         if Building.Property_Id = Property_Id then
            Result.Append (Building);
         end if;
      end loop;
      return Result;
   end Get_Building_List_From_Property_Id;
end IMO.Core.Buildings;
