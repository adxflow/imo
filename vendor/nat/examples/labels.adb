with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Buttons;
with NAT.Layout;
procedure Labels is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;
   type Update_Button is new NAT.Buttons.Button_Type with null record;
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
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Label.Create (Panel, "Native label");
   Button.Create (Panel, "Update text");
   Window.Show;
   App.Run;
end Labels;
