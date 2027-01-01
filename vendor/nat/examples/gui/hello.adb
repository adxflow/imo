with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
procedure Hello is
   Application : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
begin
   Application.Create;
   Window.Create (Application, "NAT Minimal", 800, 600);
   Panel.Create (Window);
   Button.Create (Panel, "Hello Ada");
   Window.Show;
   Application.Run;
end Hello;
