with Ada.Text_IO;
with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Tabs;
with NAT.GUI.Dialogs;
with NAT.GUI.Layout;

procedure Test_Win32_Preview is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   Tabs : NAT.GUI.Tabs.Tab_Bar_Type;
   Dialog : NAT.GUI.Dialogs.Dialog_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "Win32 preview", 320, 200);
   -- No visible windows: Run must return, and idle Stop must preserve objects.
   App.Stop;
   App.Run;
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Grid, Columns => 1);
   Label.Create (Panel, "Initial");
   Label.Set_Text ("Updated");
   Check (Label.Get_Text = "Updated", "Label readback");
   Tabs.Create (Panel);
   Check (Tabs.Is_Alive and Tabs.Get_Selected = 0, "Empty tab bar");
   Dialog.Create (Window, "Custom dialog", 240, 160);
   Dialog.Add_Button ("OK", NAT.GUI.Dialogs.Accepted);
   Check (Dialog.Is_Alive, "Dialog creation");
   -- No interactive chooser is opened by this smoke test.
   begin
      declare
         Path : constant String := NAT.GUI.Dialogs.Open_File (Window, "Bad" & Character'Val (0));
         pragma Unreferenced (Path);
      begin
         raise Program_Error with "Invalid file chooser title accepted";
      end;
   exception when NAT.GUI.GUI_Error => null;
   end;
   App.Stop;
   Check (App.Is_Alive and Window.Is_Alive and Label.Is_Alive, "Stop destroyed preview objects");
   App.Destroy;
   Check (not Window.Is_Alive and not Label.Is_Alive and not Tabs.Is_Alive and not Dialog.Is_Alive, "Owner destruction failed");
   Ada.Text_IO.Put_Line ("Win32 preview tests passed");
end Test_Win32_Preview;
