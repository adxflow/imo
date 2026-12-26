with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
procedure Hello is
   Application : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Button : NAT.Buttons.Button_Type;
begin
   Application.Create;
   Window.Create (Application, "NAT Minimal", 800, 600);
   Panel.Create (Window);
   Button.Create (Panel, "Hello Ada");
   Window.Show;
   Application.Run;
end Hello;
