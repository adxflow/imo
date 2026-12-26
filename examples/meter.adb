with Ada.Calendar.Formatting;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Units; use IMO.Units;
with IMO.Metertypes; use IMO.Metertypes;
with IMO.Building_Meters; use IMO.Building_Meters;
with IMO.Unit_Meters; use IMO.Unit_Meters;
with IMO.Building_Meter_Readings; use IMO.Building_Meter_Readings;
with IMO.Unit_Meter_Readings; use IMO.Unit_Meter_Readings;

procedure Meter is
   Property : Property_Type;
   Building : Building_Type;
   Unit : Unit_Type;
   Water : Metertype_Type;
   BM : Building_Meter_Type;
   UM : Unit_Meter_Type;
   BR : Building_Meter_Reading_Type;
   UR : Unit_Meter_Reading_Type;
   BRs : Building_Meter_Reading_List_Type;
   URs : Unit_Meter_Reading_List_Type;
   Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-01-01 00:00:00", Time_Zone => 0));

   procedure Add_Metertype (Name, Measurement_Unit : String) is
      Item : Metertype_Type;
   begin
      Item.Create;
      Item.Set_Name (Name);
      Item.Set_Unit (Measurement_Unit);
      Item.Save;
   end Add_Metertype;
begin
   IMO.Application.Initialize;
   Property.Create;
   Property.Set_Name ("Example property");
   Property.Save;
   Building.Create (Property);
   Building.Set_Name ("Main building");
   Building.Save;
   Unit.Create (Building);
   Unit.Set_Name ("Apartment 1");
   Unit.Set_Area (85.50);
   Unit.Save;

   Water.Create;
   Water.Set_Name ("Water");
   Water.Set_Unit ("m3");
   Water.Save;
   Add_Metertype ("Gas", "m3");
   Add_Metertype ("Heating", "kWh");
   Add_Metertype ("Electricity", "kWh");

   BM.Create (Building, Water);
   BM.Set_Number ("W-B001");
   BM.Set_Installed_At (Date);
   BM.Save;
   UM.Create (Unit, Water);
   UM.Set_Number ("W-U001");
   UM.Set_Installed_At (Date);
   UM.Save;

   BR.Create (BM);
   BR.Set_Date (Date);
   BR.Set_Value (123.4567);
   BR.Save;
   UR.Create (UM);
   UR.Set_Date (Date);
   UR.Set_Value (42.1234);
   UR.Save;

   BRs.Load (BM);
   for R of BRs loop
      Put_Line ("Building: " & Reading_Type'Image (R.Value) & " m3");
   end loop;
   URs.Load (UM);
   for R of URs loop
      Put_Line ("Unit: " & Reading_Type'Image (R.Value) & " m3");
   end loop;
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Meter;
