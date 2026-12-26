with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Properties; use IMO.Model.Properties;
with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Model.Units; use IMO.Model.Units;

procedure Test_Model is
   Property : Property_Record_Type;
   Building : Building_Record_Type;
   Unit : Unit_Record_Type;
   Properties : Property_Vectors.Vector;
   Buildings : Building_Vectors.Vector;
   Units : Unit_Vectors.Vector;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

begin
   -- The model needs neither Application.Initialize nor any storage.
   Check (Building.Id = No_Id, "default Building identity");
   Check (Unit.Id = No_Id, "default Unit identity");
   Check (Unit.Floor = 0, "default Unit floor");
   Check (Property.Id = No_Id, "default Property identity");
   Property.Id := 1;
   Property.Name := To_Unbounded_String ("Property A");
   Building.Id := 2;
   Building.Property_Id := Property.Id;
   Building.Name := To_Unbounded_String ("Building A");
   Unit.Id := 3;
   Unit.Building_Id := Building.Id;
   Unit.Name := To_Unbounded_String ("Unit A");
   Unit.Area := 85.50;
   Unit.Floor := 2;
   Properties.Append (Property);
   Buildings.Append (Building);
   Units.Append (Unit);

   for P of Properties loop
      Check (To_String (P.Name) = "Property A", "model Property name");
   end loop;
   for H of Buildings loop
      Check (H.Property_Id = Property.Id, "model Building relation");
      Check (To_String (H.Name) = "Building A", "model Building name");
   end loop;
   for W of Units loop
      Check (W.Building_Id = Building.Id, "model relation");
      Check (To_String (W.Name) = "Unit A", "model Unit name");
      Check (W.Area = 85.50, "model area");
      Check (W.Floor = 2, "model floor");
   end loop;
   Put_Line ("PASS: test_model");
end Test_Model;
