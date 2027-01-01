with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Entries;
with NAT.GUI.Dialogs;
with Ada.Text_IO;

procedure Test_Dialogs is
   package D renames NAT.GUI.Dialogs;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Dialog : D.Dialog_Type;
   Content : NAT.GUI.Panels.Panel_Type;
   Field : NAT.GUI.Entries.Entry_Type;
   procedure Check (Condition : Boolean; Text : String) is
   begin
      if not Condition then raise Program_Error with Text; end if;
   end Check;
begin
   App.Create;
   begin
      Dialog.Create (Window, "Unbound", 300, 180);
      raise Program_Error with "Unbound dialog parent accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Window.Create (App, "Dialogs", 500, 300);
   begin
      D.Message (Window, "Bad" & Character'Val (0), "Text");
      raise Program_Error with "Invalid message title accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Dialog.Create (Window, "Form", 400, 220);
   Content.Create (Dialog);
   Field.Create (Content, "Input");
   Dialog.Add_Button ("OK", D.Accepted);
   Dialog.Add_Button ("Cancel", D.Cancelled);
   Dialog.Add_Button ("Also cancel", D.Cancelled);
   Check (Dialog.Is_Alive and Field.Is_Alive and Field.Get_Text = "Input", "Dialog creation");
   begin
      Dialog.Add_Button ("Bad" & Character'Val (0), D.Accepted);
      raise Program_Error with "Invalid response text accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   begin
      Dialog.End_Modal (D.Cancelled);
      raise Program_Error with "Inactive End_Modal accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   begin
      Dialog.Show;
      raise Program_Error with "Modeless Show accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Dialog.Destroy;
   Check (not Dialog.Is_Alive and not Content.Is_Alive and not Field.Is_Alive and Window.Is_Alive,
          "Dialog destruction");
   Dialog.Create (Window, "Again", 300, 180);
   Content.Create (Dialog);
   Field.Create (Content);
   Window.Destroy;
   Check (not Dialog.Is_Alive and not Content.Is_Alive and not Field.Is_Alive, "Parent destruction");
   App.Destroy;
   Ada.Text_IO.Put_Line ("Dialog lifecycle tests passed");
end Test_Dialogs;
