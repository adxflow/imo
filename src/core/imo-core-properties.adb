with IMO.Database.Property;
with IMO.Database.Building;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Buildings; use IMO.Model.Buildings;

package body IMO.Core.Properties is

   procedure Save_Property (Item : in out Property_Record_Type) is
   begin
      Validate_Name (Item.Name);
      IMO.Database.Property.Save (Item);
   end Save_Property;

   function Get_Property (Id : Id_Type) return Property_Record_Type is
     (IMO.Database.Property.Get (Id));

   procedure Require_Property (Id : Id_Type) is
   begin
      if Id = No_Id then
         raise Data_Error with "Property must be saved first";
      end if;
      if Get_Property (Id).Id /= Id then
         raise Data_Error with "Invalid Property identity";
      end if;
   end Require_Property;

   procedure Delete_Property (Id : Id_Type) is
   begin
      Require_Property (Id);
      declare
         Children : constant Building_Vectors.Vector := IMO.Database.Building.Get_List;
      begin
         for Building of Children loop
            if Building.Property_Id = Id then
               raise Data_Error with "Property still contains Buildings";
            end if;
         end loop;
      end;
      IMO.Database.Property.Delete (Id);
   end Delete_Property;

   function Get_Property_List return Property_Vectors.Vector is (IMO.Database.Property.Get_List);
end IMO.Core.Properties;
