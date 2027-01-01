with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with IMO.Leases;
with IMO.Units;
with IMO.Tenants;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Leases is
   Items : IMO.Leases.Lease_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Unit_Field : Selector_Field_Type;
   Tenant_Field : Selector_Field_Type;
   Start_Date_Field : Entry_Field_Type;
   End_Date_Field : Entry_Field_Type;
   Base_Rent_Field : Entry_Field_Type;
   Service_Charges_Field : Entry_Field_Type;
   Deposit_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Unit_Field.Clear_Error;
      Tenant_Field.Clear_Error;
      Start_Date_Field.Clear_Error;
      End_Date_Field.Clear_Error;
      Base_Rent_Field.Clear_Error;
      Service_Charges_Field.Clear_Error;
      Deposit_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neuer Mietvertrag");
      Table.Select_Row (0);
      Start_Date_Field.Set_Text ("");
      End_Date_Field.Set_Text ("");
      Base_Rent_Field.Set_Text ("0");
      Service_Charges_Field.Set_Text ("0");
      Deposit_Field.Set_Text ("0");
      Info_Field.Set_Text ("");
      Unit_Field.Select_Only_Item;
      Tenant_Field.Select_Only_Item;
      Editor.Set_Status ("");
   end Reset_Form;

   procedure Load_Form is
      Row : constant Natural := Table.Selected_Row;
   begin
      if Row = 0 or else Row > Items.Count then
         Reset_Form;
         return;
      end if;
      declare
         Item : constant IMO.Leases.Lease_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Mietvertrag #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Unit_Field.Set_Id (Item.Unit_Id);
         Tenant_Field.Set_Id (Item.Tenant_Id);
         Start_Date_Field.Set_Text (Date_Image (Item.Start_Date));
         End_Date_Field.Set_Text (Date_Image (Item.End_Date));
         Base_Rent_Field.Set_Text (Money_Image (Item.Base_Rent));
         Service_Charges_Field.Set_Text (Money_Image (Item.Service_Charges));
         Deposit_Field.Set_Text (Money_Image (Item.Deposit));
         Info_Field.Set_Text (To_String (Item.Info));
         declare
            Account : IMO.Leases.Lease_Type;
         begin
            Account.Open (Editor_Id);
            Editor.Set_Status
              ("Soll: " & Money_Image (Account.Get_Rent_Total) & " € | Ist: " &
               Money_Image (Account.Get_Payment_Total) & " € | Saldo (Soll - Ist): " &
               Money_Image (Account.Get_Balance) & " € | Kautionsbestand: " &
               Money_Image (Account.Get_Deposit_Balance) & " €");
         end;
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Leases.Lease_List_Type;
      Unit_List : IMO.Units.Unit_List_Type;
      Tenant_List : IMO.Tenants.Tenant_List_Type;
   begin
      New_Items.Load;
      Unit_List.Load;
      Tenant_List.Load;
      Items := New_Items;
      Unit_Field.Clear;
      for Item of Unit_List loop
         Unit_Field.Add_Item (Item.Id, To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Tenant_Field.Clear;
      for Item of Tenant_List loop
         Tenant_Field.Add_Item (Item.Id, To_String (Item.Last_Name) & ", " & To_String (Item.First_Name) & " (#" & Image (Item.Id) & ")");
      end loop;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Unit_Field.Get_Caption (Item.Unit_Id)),
                         Text (Tenant_Field.Get_Caption (Item.Tenant_Id)),
                         Text (Date_Image (Item.Start_Date)),
                         Text (Date_Image (Item.End_Date)),
                         Text (Money_Image (Item.Base_Rent)),
                         Text (Money_Image (Item.Service_Charges)),
                         Text (Money_Image (Item.Deposit)),
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Leases.Lease_Type;
      Unit : IMO.Units.Unit_Type;
      Unit_Id : constant Id_Type := Unit_Field.Get_Id;
      Tenant : IMO.Tenants.Tenant_Type;
      Tenant_Id : constant Id_Type := Tenant_Field.Get_Id;
      Start_Date_Value : Time_Type := No_Time;
      End_Date_Value : Time_Type := No_Time;
      Base_Rent_Value : Amount_Type := 0.0;
      Service_Charges_Value : Amount_Type := 0.0;
      Deposit_Value : Amount_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Unit_Id = No_Id then
         Unit_Field.Set_Error ("Bitte auswählen");
      end if;
      if Tenant_Id = No_Id then
         Tenant_Field.Set_Error ("Bitte auswählen");
      end if;
      begin
         Start_Date_Value := Parse_Calendar_Date (Start_Date_Field.Get_Text);
         if Start_Date_Value = No_Time then
            Start_Date_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            Start_Date_Field.Set_Error ("Datum im Format JJJJ-MM-TT");
      end;
      begin
         End_Date_Value := Parse_Calendar_Date (End_Date_Field.Get_Text);
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            End_Date_Field.Set_Error ("Datum im Format JJJJ-MM-TT");
      end;
      begin
         Base_Rent_Value := Parse_Money (Base_Rent_Field.Get_Text);
      exception
         when Constraint_Error =>
            Base_Rent_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      begin
         Service_Charges_Value := Parse_Money (Service_Charges_Field.Get_Text);
      exception
         when Constraint_Error =>
            Service_Charges_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      begin
         Deposit_Value := Parse_Money (Deposit_Field.Get_Text);
      exception
         when Constraint_Error =>
            Deposit_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      if Start_Date_Value /= No_Time and then End_Date_Value /= No_Time
        and then End_Date_Value < Start_Date_Value
      then
         End_Date_Field.Set_Error ("Vor Beginn");
      end if;
      if Unit_Field.Has_Error
        or else Tenant_Field.Has_Error
        or else Start_Date_Field.Has_Error
        or else End_Date_Field.Has_Error
        or else Base_Rent_Field.Has_Error
        or else Service_Charges_Field.Has_Error
        or else Deposit_Field.Has_Error
        or else Info_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Unit.Open (Unit_Id);
         Tenant.Open (Tenant_Id);
         Item.Create (Unit, Tenant);
      else
         Item.Open (Editor_Id);
         if Item.Get_Unit_Id /= Unit_Id then
            Unit_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
         if Item.Get_Tenant_Id /= Tenant_Id then
            Tenant_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      Item.Set_Start_Date (Start_Date_Value);
      Item.Set_End_Date (End_Date_Value);
      Item.Set_Base_Rent (Base_Rent_Value);
      Item.Set_Service_Charges (Service_Charges_Value);
      Item.Set_Deposit (Deposit_Value);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Leases.Lease_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Mietvertrag",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Einheit");
      Table.Add_Column ("Mieter", 180);
      Table.Add_Column ("Beginn", 120);
      Table.Add_Column ("Ende", 120);
      Table.Add_Column ("Kaltmiete (€)", 120);
      Table.Add_Column ("Nebenkosten (€)", 120);
      Table.Add_Column ("Kaution (€)", 120);
      Table.Add_Column ("Info", 140);
      Editor.Create (Parent, "Neuer Mietvertrag", Perform'Access);
      Editor.Add_Selector (Unit_Field, "Einheit");
      Editor.Add_Selector (Tenant_Field, "Mieter");
      Editor.Add_Field (Start_Date_Field, "Beginn (JJJJ-MM-TT)");
      Editor.Add_Field (End_Date_Field, "Ende (JJJJ-MM-TT)");
      Editor.Add_Field (Base_Rent_Field, "Kaltmiete (€)");
      Editor.Add_Field (Service_Charges_Field, "Nebenkosten (€)");
      Editor.Add_Field (Deposit_Field, "Kaution (€)");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Leases;
