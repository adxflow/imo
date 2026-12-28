with Ada.Calendar.Formatting;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Invoices;

procedure Invoice is
   Property : Property_Type;
   Building : Building_Type;
   Item : IMO.Invoices.Invoice_Type;
   Invoices : IMO.Invoices.Invoice_List_Type;
begin
   IMO.Application.Initialize;
   Property.Create;
   Property.Set_Name ("Example property");
   Property.Save;
   Building.Create (Property);
   Building.Set_Name ("Main building");
   Building.Save;

   Item.Create (Building);
   Item.Set_Number ("RE-2026-001");
   Item.Set_Date (Time_Type (Ada.Calendar.Formatting.Value ("2026-12-01 00:00:00", Time_Zone => 0)));
   Item.Set_Supplier ("Example supplier");
   Item.Set_Amount (123.45);
   Item.Set_Allocatable (True);
   Item.Save;

   Invoices.Load (Building);
   for R of Invoices loop
      Put_Line (To_String (R.Number) & "  " & Amount_Type'Image (R.Amount) & " EUR" &
                "  Allocatable: " & Boolean'Image (R.Allocatable));
   end loop;
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Invoice;
