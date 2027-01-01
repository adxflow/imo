with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings;
with IMO.Bank_Import;
with IMO.GUI.Components.Dialog;
with IMO.GUI.Components.Field; use IMO.GUI.Components.Field;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;
with NAT.GUI.Buttons;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with NAT.GUI.Styles;

package body IMO.GUI.Bank_Import is
   Card, Actions : NAT.GUI.Panels.Panel_Type;
   Path_Field : Entry_Field_Type;
   Instructions, Status : NAT.GUI.Labels.Label_Type;
   type Browse_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Browse_Button);
   type Import_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Import_Button);
   Browse : Browse_Button;
   Import_Action : Import_Button;

   overriding procedure On_Click (Item : in out Browse_Button) is
      pragma Unreferenced (Item);
   begin
      declare
         Filename : constant String := IMO.GUI.Components.Dialog.Choose_File ("CSV-CAMT V8 auswählen");
      begin
         if Filename /= "" then
            Path_Field.Set_Text (Filename);
            Path_Field.Clear_Error;
            Status.Set_Text ("");
         end if;
      end;
   exception
      when E : others =>
         Status.Set_Text (Ada.Exceptions.Exception_Message (E));
         Status.Set_Foreground ((180, 35, 35));
   end On_Click;

   overriding procedure On_Click (Item : in out Import_Button) is
      pragma Unreferenced (Item);
      Result : IMO.Bank_Import.Import_Result_Type;
      Filename : constant String := Ada.Strings.Fixed.Trim (Path_Field.Get_Text, Ada.Strings.Both);
   begin
      Path_Field.Clear_Error;
      Status.Set_Text ("");
      if Filename = "" then
         Path_Field.Set_Error ("Bitte CSV-Datei auswählen");
         return;
      end if;
      IMO.Bank_Import.Import_CSV (Filename, Result);
      Status.Set_Foreground (Green);
      Status.Set_Text ("Import abgeschlossen: " & Image (Result.Inserted) & " neu, " &
                       Image (Result.Duplicates) & " bereits vorhanden, " &
                       Image (Result.Pending) & " vorgemerkt (übersprungen).");
   exception
      when E : others =>
         Status.Set_Foreground ((180, 35, 35));
         Status.Set_Text (Ada.Exceptions.Exception_Message (E));
   end On_Click;

   procedure Refresh is
   begin
      Path_Field.Clear_Error;
      Path_Field.Set_Text ("");
      Status.Set_Text ("");
   end Refresh;

   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Card.Create (Parent, Expand => False);
      Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 10);
      Style_Card (Card);
      Instructions.Create (Card, "Sparkasse: CSV-CAMT V8. Bankkonto vorher anlegen; nur gebuchte Umsätze werden importiert.");
      Style_Label (Instructions, Muted);
      Path_Field.Create (Card, "CSV-Datei (Pfad auf dem IMO-Rechner)");
      Actions.Create (Card, Expand => False);
      Actions.Set_Layout (NAT.GUI.Layout.Horizontal, Spacing => 8);
      Browse.Create (Actions, "Datei auswählen");
      Import_Action.Create (Actions, "Importieren");
      Import_Action.Set_Background ((41, 90, 130));
      Import_Action.Set_Foreground (White);
      Import_Action.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Status.Create (Card, "");
      Style_Label (Status, Muted);
      Refresh;
   end Build;
end IMO.GUI.Bank_Import;
