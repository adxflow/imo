with Ada.Calendar.Formatting;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with IMO;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties; use IMO.Properties;
with IMO.Buildings; use IMO.Buildings;
with IMO.Invoices;

procedure Test_Invoices is
   package I renames IMO.Invoices;
   P : Property_Type;
   B, Other_Building : Building_Type;
   Draft, Other, Edited, Pending : I.Invoice_Type;
   List : I.Invoice_List_Type;
   Snapshot : I.Invoice_Record_Type;
   Buildings : Building_List_Type;
   Id : Id_Type;
   Date : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-12-01 00:00:00", Time_Zone => 0));
   Earlier : constant Time_Type :=
     Time_Type (Ada.Calendar.Formatting.Value ("2026-11-30 00:00:00", Time_Zone => 0));

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Reject_Save (Message : String) is
   begin
      begin
         Draft.Save;
         raise Program_Error with Message;
      exception
         when IMO.Data_Error => null;
      end;
      Check (Draft.Get_Id = No_Id, "Failed save assigned an ID");
      List.Load;
      Check (List.Is_Empty, "Failed save inserted data");
   end Reject_Save;

begin
   IMO.Application.Initialize;
   P.Create; P.Set_Name ("Property"); P.Save;
   B.Create (P); B.Set_Name ("Building");
   begin
      Draft.Create (B);
      raise Program_Error with "Unsaved parent accepted";
   exception
      when IMO.Data_Error => null;
   end;
   B.Save;
   Other_Building.Create (P); Other_Building.Set_Name ("Other"); Other_Building.Save;
   Draft.Create (B);
   Check (Draft.Get_Id = No_Id and Draft.Get_Building_Id = B.Get_Id, "New invoice");
   Check (not Draft.Get_Allocatable, "New invoice defaults to non-allocatable");
   Reject_Save ("Blank number accepted");
   Draft.Set_Number ("  ");
   Reject_Save ("Whitespace number accepted");
   Draft.Set_Number ("2026-001");
   Reject_Save ("Missing supplier accepted");
   Draft.Set_Supplier ("Supplier");
   Reject_Save ("Missing date accepted");
   Draft.Set_Date (Date);
   Reject_Save ("Zero amount accepted");
   Draft.Set_Amount (-1.0);
   Reject_Save ("Negative amount accepted");
   Draft.Set_Amount (123.45);
   Draft.Set_Due_Date (Earlier);
   Reject_Save ("Early due date accepted");
   Draft.Set_Due_Date (No_Time);
   Draft.Set_Info ("Example");
   Draft.Save;
   Id := Draft.Get_Id;
   Check (Id /= No_Id and Draft.Get_Due_Date = No_Time, "Saved invoice");

   Other.Create (Other_Building);
   Other.Set_Number ("2026-002"); Other.Set_Supplier ("Other supplier");
   Other.Set_Date (Date); Other.Set_Due_Date (Date); Other.Set_Amount (0.01); Other.Save;
   List.Load;
   Check (List.Count = 2, "All invoices");
   List.Load (B);
   Check (List.Count = 1, "Filtered invoices");
   Snapshot := List.First_Element;
   Check (Snapshot.Id = Id and Snapshot.Amount = 123.45 and not Snapshot.Allocatable, "Snapshot values");
   Buildings.Load;
   for Building of Buildings loop
      List.Load (Building);
      Check (List.Count = 1 and List.First_Element.Building_Id = Building.Id,
             "Record filter");
   end loop;
   Edited.Open (Id);
   Check (Edited.Get_Number = "2026-001" and Edited.Get_Supplier = "Supplier"
          and Edited.Get_Date = Date and Edited.Get_Info = "Example"
          and Edited.Get_Amount = 123.45 and not Edited.Get_Allocatable, "Open values");
   Edited.Set_Amount (234.56);
   Edited.Set_Allocatable (True);
   Edited.Save;
   Check (Edited.Get_Id = Id and Snapshot.Amount = 123.45, "Update and detached snapshot");
   List.Clear;
   Check (List.Is_Empty, "Clear snapshot");
   List.Load (B);
   Check (List.Count = 1 and List.First_Element.Amount = 234.56
          and List.First_Element.Allocatable and not Snapshot.Allocatable, "Saved update");

   begin
      B.Delete;
      raise Program_Error with "Building with invoice deleted";
   exception
      when IMO.Data_Error => null;
   end;
   declare
      Reopened : I.Invoice_Type;
   begin
      Reopened.Open (Id);
      Check (Reopened.Get_Allocatable, "True value persisted in memory");
      Reopened.Set_Allocatable (False);
      Reopened.Save;
      List.Load (B);
      Check (not List.First_Element.Allocatable, "False update persisted in memory");
   end;
   Pending.Create (B);
   Pending.Set_Number ("Pending"); Pending.Set_Supplier ("Supplier");
   Pending.Set_Date (Date); Pending.Set_Amount (1.0);
   Edited.Delete;
   Check (Edited.Get_Amount = 0.0 and not Edited.Get_Allocatable, "Delete resets data");
   B.Delete;
   begin
      Pending.Save;
      raise Program_Error with "Orphan invoice accepted";
   exception
      when IMO.Not_Found => null;
   end;
   List.Load;
   Check (List.Count = 1 and List.First_Element.Id = Other.Get_Id, "Delete only selected invoice");
   IMO.Application.Shutdown;
   Check (List.Count = 1, "Detached snapshot survives shutdown");
   IMO.Application.Initialize;
   begin
      Other.Save;
      raise Program_Error with "Stale invoice accepted";
   exception
      when IMO.State_Error => null;
   end;
   List.Load;
   Check (List.Is_Empty, "Memory reset");
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_invoices");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_Invoices;
