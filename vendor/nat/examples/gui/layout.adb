with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Layout;

procedure Layout is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Root : NAT.GUI.Panels.Panel_Type;
   type Panel_Array is array (NAT.GUI.Layout.Layout_Type) of NAT.GUI.Panels.Panel_Type;
   type Button_Array is array (NAT.GUI.Layout.Layout_Type, Positive range 1 .. 4)
     of NAT.GUI.Buttons.Button_Type;
   Panels : Panel_Array;
   Buttons : Button_Array;
begin
   App.Create;
   Window.Create (App, "NAT - Layout Examples", 1100, 400);
   Root.Create (Window);
   Root.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 16, Spacing => 12);
   for Mode in NAT.GUI.Layout.Layout_Type loop
      Panels (Mode).Create (Root);
      Panels (Mode).Set_Layout (Mode, Padding => 12, Spacing => 8, Columns => 2);
      for I in 1 .. 4 loop
         Buttons (Mode, I).Create
           (Panels (Mode), NAT.GUI.Layout.Layout_Type'Image (Mode) & Positive'Image (I));
      end loop;
   end loop;
   Window.Show;
   App.Run;
end Layout;
