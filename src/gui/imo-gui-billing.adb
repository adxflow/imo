with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with Ada.Calendar;
with IMO.Billing;
with IMO.Leases;
with IMO.GUI.Components.Selector; use IMO.GUI.Components.Selector;
with IMO.GUI.Components.Lease_Selector;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Billing is
   Items : IMO.Billing.Billing_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Lease_Field : Selector_Field_Type;
   Start_Date_Field : Entry_Field_Type;
   End_Date_Field : Entry_Field_Type;
   Costs_Field : Entry_Field_Type;
   Prepayments_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Lease_Field.Clear_Error;
      Start_Date_Field.Clear_Error;
      End_Date_Field.Clear_Error;
      Costs_Field.Clear_Error;
      Prepayments_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neue Abrechnung");
      Table.Select_Row (0);
      Start_Date_Field.Set_Text ("");
      End_Date_Field.Set_Text ("");
      Costs_Field.Set_Text ("0");
      Prepayments_Field.Set_Text ("0");
      Info_Field.Set_Text ("");
      Lease_Field.Select_Only_Item;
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
         Item : constant IMO.Billing.Billing_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Abrechnung #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Lease_Field.Set_Id (Item.Lease_Id);
         Start_Date_Field.Set_Text (Date_Image (Item.Start_Date));
         End_Date_Field.Set_Text (Date_Image (Item.End_Date));
         Costs_Field.Set_Text (Money_Image (Item.Costs));
         Prepayments_Field.Set_Text (Money_Image (Item.Prepayments));
         Info_Field.Set_Text (To_String (Item.Info));
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Billing.Billing_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      IMO.GUI.Components.Lease_Selector.Load (Lease_Field);
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Text (Lease_Field.Get_Caption (Item.Lease_Id)),
                         Text (Date_Image (Item.Start_Date)),
                         Text (Date_Image (Item.End_Date)),
                         Text (Money_Image (Item.Costs)),
                         Text (Money_Image (Item.Prepayments)),
                         Item.Info,
                         Text (Money_Image (IMO.Billing.Get_Balance (Item)))));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Billing.Billing_Type;
      Lease : IMO.Leases.Lease_Type;
      Lease_Id : constant Id_Type := Lease_Field.Get_Id;
      Start_Date_Value : Time_Type := No_Time;
      End_Date_Value : Time_Type := No_Time;
      Costs_Value : Amount_Type := 0.0;
      Prepayments_Value : Amount_Type := 0.0;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Lease_Id = No_Id then
         Lease_Field.Set_Error ("Bitte auswählen");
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
         if End_Date_Value = No_Time then
            End_Date_Field.Set_Error ("Pflichtfeld");
         end if;
      exception
         when Constraint_Error | Ada.Calendar.Time_Error =>
            End_Date_Field.Set_Error ("Datum im Format JJJJ-MM-TT");
      end;
      begin
         Costs_Value := Parse_Money (Costs_Field.Get_Text);
      exception
         when Constraint_Error =>
            Costs_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      begin
         Prepayments_Value := Parse_Money (Prepayments_Field.Get_Text);
      exception
         when Constraint_Error =>
            Prepayments_Field.Set_Error ("Ungültiger Betrag (max. 2 Nachkommastellen)");
      end;
      if Start_Date_Value /= No_Time and then End_Date_Value /= No_Time
        and then End_Date_Value < Start_Date_Value
      then
         End_Date_Field.Set_Error ("Vor Beginn");
      end if;
      if Lease_Field.Has_Error
        or else Start_Date_Field.Has_Error
        or else End_Date_Field.Has_Error
        or else Costs_Field.Has_Error
        or else Prepayments_Field.Has_Error
        or else Info_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Lease.Open (Lease_Id);
         Item.Create (Lease);
      else
         Item.Open (Editor_Id);
         if Item.Get_Lease_Id /= Lease_Id then
            Lease_Field.Set_Error ("Änderung nicht erlaubt");
            return False;
         end if;
      end if;
      Item.Set_Start_Date (Start_Date_Value);
      Item.Set_End_Date (End_Date_Value);
      Item.Set_Costs (Costs_Value);
      Item.Set_Prepayments (Prepayments_Value);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Billing.Billing_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Abrechnung",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Mietvertrag");
      Table.Add_Column ("Beginn", 120);
      Table.Add_Column ("Ende", 120);
      Table.Add_Column ("Kostenanteil (€)", 120);
      Table.Add_Column ("Geleistete Vorauszahlungen (€)", 120);
      Table.Add_Column ("Info", 140);
      Table.Add_Column ("Saldo (€)", 120);
      Editor.Create (Parent, "Neue Abrechnung", Perform'Access);
      Editor.Add_Selector (Lease_Field, "Mietvertrag");
      Editor.Add_Field (Start_Date_Field, "Beginn (JJJJ-MM-TT)");
      Editor.Add_Field (End_Date_Field, "Ende (JJJJ-MM-TT)");
      Editor.Add_Field (Costs_Field, "Kostenanteil (€)");
      Editor.Add_Field (Prepayments_Field, "Geleistete Vorauszahlungen (€)");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Billing;
