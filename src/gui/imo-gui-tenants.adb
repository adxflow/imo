with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with IMO.Types; use IMO.Types;
with IMO.Tenants;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Editor; use IMO.GUI.Components.Editor;
with IMO.GUI.Components.Table;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package body IMO.GUI.Tenants is
   Items : IMO.Tenants.Tenant_List_Type;
   Table_Card : NAT.GUI.Panels.Panel_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor : Editor_Type;
   Salutation_Field : Entry_Field_Type;
   First_Name_Field : Entry_Field_Type;
   Last_Name_Field : Entry_Field_Type;
   Email_Field : Entry_Field_Type;
   Phone_Field : Entry_Field_Type;
   Account_Name_Field : Entry_Field_Type;
   IBAN_Field : Entry_Field_Type;
   BIC_Field : Entry_Field_Type;
   Info_Field : Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   procedure Clear_Errors is
   begin
      Salutation_Field.Clear_Error;
      First_Name_Field.Clear_Error;
      Last_Name_Field.Clear_Error;
      Email_Field.Clear_Error;
      Phone_Field.Clear_Error;
      Account_Name_Field.Clear_Error;
      IBAN_Field.Clear_Error;
      BIC_Field.Clear_Error;
      Info_Field.Clear_Error;
   end Clear_Errors;

   procedure Reset_Form is
   begin
      Clear_Errors;
      Editor_Id := No_Id;
      Editor.Set_Title ("Neuer Mieter");
      Table.Select_Row (0);
      Salutation_Field.Set_Text ("");
      First_Name_Field.Set_Text ("");
      Last_Name_Field.Set_Text ("");
      Email_Field.Set_Text ("");
      Phone_Field.Set_Text ("");
      Account_Name_Field.Set_Text ("");
      IBAN_Field.Set_Text ("");
      BIC_Field.Set_Text ("");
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
         Item : constant IMO.Tenants.Tenant_Record_Type :=
           Items.Element (Positive (Row));
      begin
         Clear_Errors;
         Editor_Id := Item.Id;
         Editor.Set_Title ("Mieter #" & Image (Editor_Id));
         Editor.Set_Status ("");
         Salutation_Field.Set_Text (To_String (Item.Salutation));
         First_Name_Field.Set_Text (To_String (Item.First_Name));
         Last_Name_Field.Set_Text (To_String (Item.Last_Name));
         Email_Field.Set_Text (To_String (Item.Email));
         Phone_Field.Set_Text (To_String (Item.Phone));
         Account_Name_Field.Set_Text (To_String (Item.Account_Name));
         IBAN_Field.Set_Text (To_String (Item.IBAN));
         BIC_Field.Set_Text (To_String (Item.BIC));
         Info_Field.Set_Text (To_String (Item.Info));
      end;
   end Load_Form;

   procedure Refresh is
      New_Items : IMO.Tenants.Tenant_List_Type;
   begin
      New_Items.Load;
      Items := New_Items;
      Table.Clear;
      for Item of Items loop
         Table.Add_Row ((Text (Image (Item.Id)),
                         Item.Last_Name,
                         Item.First_Name,
                         Item.Salutation,
                         Item.Email,
                         Item.Phone,
                         Item.Account_Name,
                         Item.IBAN,
                         Item.BIC,
                         Item.Info));
      end loop;
      Reset_Form;
   end Refresh;

   function Save_Entity return Boolean is
      Item : IMO.Tenants.Tenant_Type;
   begin
      Clear_Errors;
      Editor.Set_Status ("");
      if Ada.Strings.Fixed.Trim (Last_Name_Field.Get_Text, Both) = "" then
         Last_Name_Field.Set_Error ("Pflichtfeld");
      end if;
      if Salutation_Field.Has_Error
        or else First_Name_Field.Has_Error
        or else Last_Name_Field.Has_Error
        or else Email_Field.Has_Error
        or else Phone_Field.Has_Error
        or else Account_Name_Field.Has_Error
        or else IBAN_Field.Has_Error
        or else BIC_Field.Has_Error
        or else Info_Field.Has_Error
      then
         return False;
      end if;

      if Editor_Id = No_Id then
         Item.Create;
      else
         Item.Open (Editor_Id);
      end if;
      Item.Set_Salutation (Salutation_Field.Get_Text);
      Item.Set_First_Name (First_Name_Field.Get_Text);
      Item.Set_Last_Name (Last_Name_Field.Get_Text);
      Item.Set_Email (Email_Field.Get_Text);
      Item.Set_Phone (Phone_Field.Get_Text);
      Item.Set_Account_Name (Account_Name_Field.Get_Text);
      Item.Set_IBAN (IBAN_Field.Get_Text);
      Item.Set_BIC (BIC_Field.Get_Text);
      Item.Set_Info (Info_Field.Get_Text);
      Item.Save;
      return True;
   end Save_Entity;

   procedure Delete_Entity is
      Item : IMO.Tenants.Tenant_Type;
   begin
      Item.Open (Editor_Id);
      Item.Delete;
   end Delete_Entity;

   procedure Perform (Action : Action_Kind) is
   begin
      Editor.Execute (Action, Editor_Id, "Mieter",
                      Reset_Form'Access, Save_Entity'Access,
                      Delete_Entity'Access, Refresh'Access);
   end Perform;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Table.Set_Handler (Load_Form'Access);
      Create_Table (Table_Card, Parent, Table, "Nachname");
      Table.Add_Column ("Vorname", 140);
      Table.Add_Column ("Anrede", 140);
      Table.Add_Column ("E-Mail", 140);
      Table.Add_Column ("Telefon", 140);
      Table.Add_Column ("Kontoinhaber", 140);
      Table.Add_Column ("IBAN", 140);
      Table.Add_Column ("BIC / SWIFT", 140);
      Table.Add_Column ("Info", 140);
      Editor.Create (Parent, "Neuer Mieter", Perform'Access);
      Editor.Add_Field (Salutation_Field, "Anrede");
      Editor.Add_Field (First_Name_Field, "Vorname");
      Editor.Add_Field (Last_Name_Field, "Nachname");
      Editor.Add_Field (Email_Field, "E-Mail");
      Editor.Add_Field (Phone_Field, "Telefon");
      Editor.Add_Field (Account_Name_Field, "Kontoinhaber");
      Editor.Add_Field (IBAN_Field, "IBAN");
      Editor.Add_Field (BIC_Field, "BIC / SWIFT");
      Editor.Add_Field (Info_Field, "Info");
      Refresh;
   end Build;
end IMO.GUI.Tenants;
