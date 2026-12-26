with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
with NAT.Layout;
with Ada.Text_IO;
procedure Test_Layout is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel, Compact : NAT.Panels.Panel_Type;
   A, B, C : NAT.Buttons.Button_Type;
begin
   App.Create;
   for Mode in NAT.Layout.Layout_Type loop
      Window.Create (App, "Layout", 480, 320);
      Panel.Create (Window);
      Panel.Set_Layout (Mode, Padding => 16, Spacing => 8, Columns => 2);
      A.Create (Panel, "One");
      B.Create (Panel, "Two");
      Compact.Create (Panel, Expand => False);
      C.Create (Compact, "Three");
      begin
         Panel.Set_Layout (Mode);
         raise Program_Error with "Layout accepted after children";
      exception
         when NAT.GUI_Error => null;
      end;
      Window.Destroy;
      if A.Is_Alive or B.Is_Alive or C.Is_Alive or Compact.Is_Alive then raise Program_Error; end if;
   end loop;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Layout tests passed");
end Test_Layout;
