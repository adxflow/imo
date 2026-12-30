with IMO.Database.Unit;
with IMO.Database.Unit_Meter;
with IMO.Database.Lease;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Core.Buildings;

package body IMO.Core.Units is

   procedure Save_Unit (Item : in out Unit_Record_Type) is
   begin
      Buildings.Require_Building (Item.Building_Id);
      Validate_Name (Item.Name);
      if Item.Area <= 0.0 then
         raise Data_Error with "Unit area must be positive";
      end if;
      if Item.Id /= No_Id and then Get_Unit (Item.Id).Building_Id /= Item.Building_Id then
         raise Data_Error with "Unit cannot be moved to another Building";
      end if;
      IMO.Database.Unit.Save (Item);
   end Save_Unit;

   function Get_Unit (Id : Id_Type) return Unit_Record_Type is
     (IMO.Database.Unit.Get (Id));

   procedure Require_Unit (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Unit must be saved first";
      end if;
      if Get_Unit (Id).Id /= Id then
         raise Data_Error with "Invalid Unit identity";
      end if;
   end Require_Unit;

   procedure Delete_Unit (Id : Id_Type) is
   begin
      Require_Unit (Id);
      for Meter of IMO.Database.Unit_Meter.Get_List loop
         if Meter.Unit_Id = Id then
            raise Data_Error with "Unit still contains meters";
         end if;
      end loop;
      for Lease of IMO.Database.Lease.Get_List loop
         if Lease.Unit_Id = Id then
            raise Data_Error with "Unit still has leases";
         end if;
      end loop;
      IMO.Database.Unit.Delete (Id);
   end Delete_Unit;

   function Get_Unit_List return Unit_Vectors.Vector is
     (IMO.Database.Unit.Get_List);

   function Get_Unit_List_From_Building_Id
     (Building_Id : Id_Type) return Unit_Vectors.Vector
   is
      Result : Unit_Vectors.Vector;
   begin
      Buildings.Require_Building (Building_Id);
      for Unit of Get_Unit_List loop
         if Unit.Building_Id = Building_Id then
            Result.Append (Unit);
         end if;
      end loop;
      return Result;
   end Get_Unit_List_From_Building_Id;
end IMO.Core.Units;
