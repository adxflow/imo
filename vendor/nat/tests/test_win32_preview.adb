with Ada.Text_IO;
with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Tabs;
with NAT.Dialogs;
with NAT.Layout;

procedure Test_Win32_Preview is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;
   Tabs : NAT.Tabs.Tab_Bar_Type;
   Dialog : NAT.Dialogs.Dialog_Type;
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
   Panel.Set_Layout (NAT.Layout.Grid, Columns => 1);
   Label.Create (Panel, "Initial");
   Label.Set_Text ("Updated");
   Check (Label.Get_Text = "Updated", "Label readback");
   Tabs.Create (Panel);
   Check (Tabs.Is_Alive and Tabs.Get_Selected = 0, "Empty tab bar");
   Dialog.Create (Window, "Custom dialog", 240, 160);
   Dialog.Add_Button ("OK", NAT.Dialogs.Accepted);
   Check (Dialog.Is_Alive, "Dialog creation");
   -- No interactive chooser is opened by this smoke test.
   begin
      declare
         Path : constant String := NAT.Dialogs.Open_File (Window, "Bad" & Character'Val (0));
         pragma Unreferenced (Path);
      begin
         raise Program_Error with "Invalid file chooser title accepted";
      end;
   exception when NAT.GUI_Error => null;
   end;
   App.Stop;
   Check (App.Is_Alive and Window.Is_Alive and Label.Is_Alive, "Stop destroyed preview objects");
   App.Destroy;
   Check (not Window.Is_Alive and not Label.Is_Alive and not Tabs.Is_Alive and not Dialog.Is_Alive, "Owner destruction failed");
   Ada.Text_IO.Put_Line ("Win32 preview tests passed");
end Test_Win32_Preview;
