with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Buttons;
with NAT.GUI.Layout;
procedure Labels is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   type Update_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Update_Button);
   overriding procedure On_Click (Item : in out Update_Button) is
      pragma Unreferenced (Item);
   begin
      Label.Set_Text ("Hello from NAT!");
   end On_Click;
   Button : Update_Button;
begin
   App.Create;
   Window.Create (App, "NAT - Labels", 400, 200);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Label.Create (Panel, "Native label");
   Button.Create (Panel, "Update text");
   Window.Show;
   App.Run;
end Labels;
