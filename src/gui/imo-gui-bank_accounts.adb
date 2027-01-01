with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Bank_Accounts;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Bank_Accounts is
   Items : IMO.Bank_Accounts.Bank_Account_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Name_Field : Entry_Field_Type;
   Bank_Name_Field : Entry_Field_Type;
   Account_Holder_Field : Entry_Field_Type;
   IBAN_Field : Entry_Field_Type;
   BIC_Field : Entry_Field_Type;
   Currency_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Name_Field.Clear_Error;
      Bank_Name_Field.Clear_Error;
      Account_Holder_Field.Clear_Error;
      IBAN_Field.Clear_Error;
      BIC_Field.Clear_Error;
      Currency_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neues Bankkonto");
      Table.Select_Row (0);
      Name_Field.Set_Text ("");
      Bank_Name_Field.Set_Text ("");
      Account_Holder_Field.Set_Text ("");
      IBAN_Field.Set_Text ("");
      BIC_Field.Set_Text ("");
      Currency_Field.Set_Text ("EUR");
      Info_Field.Set_Text ("");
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
         Item : constant IMO.Bank_Accounts.Bank_Account_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Bankkonto #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Name_Field.Set_Text (To_String (Item.Name));
         Bank_Name_Field.Set_Text (To_String (Item.Bank_Name));
         Account_Holder_Field.Set_Text (To_String (Item.Account_Holder));
         IBAN_Field.Set_Text (To_String (Item.IBAN));
         BIC_Field.Set_Text (To_String (Item.BIC));
         Currency_Field.Set_Text (To_String (Item.Currency));
         Info_Field.Set_Text (To_String (Item.Info));
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Bank_Accounts.Bank_Account_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Name,
                         Item.Bank_Name,
                         Item.Account_Holder,
                         Item.IBAN,
                         Item.BIC,
                         Item.Currency,
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Bank_Accounts.Bank_Account_Type;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Ada.Strings.Fixed.Trim (Name_Field.Get_Text, Both) = "" then
         Name_Field.Set_Error ("Pflichtfeld");
      end if;
      if Ada.Strings.Fixed.Trim (IBAN_Field.Get_Text, Both) = "" then
         IBAN_Field.Set_Error ("Pflichtfeld");
      end if;
      if Ada.Strings.Fixed.Trim (Currency_Field.Get_Text, Both) = "" then
         Currency_Field.Set_Error ("Pflichtfeld");
      end if;
      if Name_Field.Has_Error or else IBAN_Field.Has_Error or else Currency_Field.Has_Error then
         return False;
      end if;

      if Editor_Id = No_Id then
         Item.Create;
      else
         Item.Open (Editor_Id);
      end if;
      Item.Set_Name (Name_Field.Get_Text);
      Item.Set_Bank_Name (Bank_Name_Field.Get_Text);
      Item.Set_Account_Holder (Account_Holder_Field.Get_Text);
      Item.Set_IBAN (IBAN_Field.Get_Text);
      Item.Set_BIC (BIC_Field.Get_Text);
      Item.Set_Currency (Currency_Field.Get_Text);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Bank_Accounts.Bank_Account_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Bankkonto",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Bezeichnung");
      Table.Add_Column ("Bank", 140);
      Table.Add_Column ("Kontoinhaber", 140);
      Table.Add_Column ("IBAN", 250);
      Table.Add_Column ("BIC / SWIFT", 140);
      Table.Add_Column ("Währung", 140);
      Table.Add_Column ("Info", 140);
      Editor.Create (Parent, "Neues Bankkonto", Perform'Access);
      Editor.Add_Field (Name_Field, "Bezeichnung");
      Editor.Add_Field (Bank_Name_Field, "Bank");
      Editor.Add_Field (Account_Holder_Field, "Kontoinhaber");
      Editor.Add_Field (IBAN_Field, "IBAN");
      Editor.Add_Field (BIC_Field, "BIC / SWIFT");
      Editor.Add_Field (Currency_Field, "Währung");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Bank_Accounts;
