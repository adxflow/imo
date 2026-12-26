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
   Check (Building.Get_Id = No_Id, "default Building identity");
   Check (Unit.Get_Id = No_Id, "default Unit identity");
   Check (Unit.Get_Floor = 0, "default Unit floor");
   Check (Property.Get_Id = No_Id, "default Property identity");
   Property.Id := 1;
   Property.Name := To_Unbounded_String ("Property A");
   Building.Id := 2;
   Building.Property_Id := Property.Get_Id;
   Building.Name := To_Unbounded_String ("Building A");
   Unit.Id := 3;
   Unit.Building_Id := Building.Get_Id;
   Unit.Name := To_Unbounded_String ("Unit A");
   Unit.Area := 85.50;
   Unit.Floor := 2;
   Properties.Append (Property);
   Buildings.Append (Building);
   Units.Append (Unit);

   for P of Properties loop
      Check (P.Get_Name = "Property A", "model Property getter");
   end loop;
   for H of Buildings loop
      Check (H.Get_Property_Id = Property.Get_Id, "model Building relation");
      Check (H.Get_Name = "Building A", "model Building getter");
   end loop;
   for W of Units loop
      Check (W.Get_Building_Id = Building.Get_Id, "model relation");
      Check (W.Get_Name = "Unit A", "model Unit getter");
      Check (W.Get_Area = 85.50, "model area");
      Check (W.Get_Floor = 2, "model floor");
   end loop;
   Put_Line ("PASS: test_model");
end Test_Model;
