with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;

procedure Test_Validation is

   Root_Property : Property_Type;
   Building : Building_Type;
   Unit : Unit_Type;
   Buildings : Building_List_Type;
   Units : Unit_List_Type;
   Building_Id, Unit_Id : Id_Type;
   Saved_Building : Building_Record_Type;
   Saved_Unit : Unit_Record_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   IMO.Application.Initialize;
   Root_Property.Create;
   Root_Property.Set_Name ("Property A");
   Root_Property.Save;
   Building.Create (Root_Property);
   Building.Set_Name ("   ");
   begin
      Building.Save;
      raise Program_Error with "blank Building name accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Buildings.Load;
   Check (Building.Get_Id = No_Id and Buildings.Is_Empty, "invalid draft not inserted");
   Building.Set_Name ("Valid Building");
   Building.Save;
   Building_Id := Building.Get_Id;
   Buildings.Load;
   Saved_Building := Buildings.First_Element;

   Building.Set_Name ("");
   begin
      Building.Save;
      raise Program_Error with "invalid Building update accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Buildings.Load;
   Check (Buildings.Count = 1 and then Buildings.First_Element = Saved_Building,
          "failed Building update leaves storage unchanged");
   Check (Building.Get_Id = Building_Id, "failed update retains Building identity");
   Building.Set_Name ("Corrected Building");
   Building.Save;

   Unit.Create (Building);
   Unit.Set_Name ("   ");
   Unit.Set_Area (25.00);
   begin
      Unit.Save;
      raise Program_Error with "blank Unit name accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Unit.Set_Name ("Valid Unit");
   Unit.Set_Area (-1.00);
   begin
      Unit.Save;
      raise Program_Error with "negative area accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Units.Load;
   Check (Unit.Get_Id = No_Id and Units.Is_Empty, "invalid Unit not inserted");

   Unit.Set_Area (0.01);
   Unit.Save;
   Unit_Id := Unit.Get_Id;
   Units.Load;
   Saved_Unit := Units.First_Element;
   Check (Saved_Unit.Area = 0.01, "small positive area accepted");

   Unit.Set_Name ("Local edit");
   Unit.Set_Area (0.0);
   begin
      Unit.Save;
      raise Program_Error with "invalid Unit update accepted";
   exception
      when IMO.Data_Error => null;
   end;
   Units.Load;
   Check (Units.Count = 1 and then Units.First_Element = Saved_Unit,
          "failed Unit update leaves storage unchanged");
   Check (Unit.Get_Id = Unit_Id, "failed update retains Unit identity");

   Unit.Set_Area (20.50);
   Unit.Save;
   Units.Load;
   Check (Unit.Get_Id = Unit_Id and Units.Count = 1, "corrected update");
   Check (To_String (Units.First_Element.Name) = "Local edit" and
          Units.First_Element.Area = 20.50, "corrected data persisted");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_validation");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Validation;
