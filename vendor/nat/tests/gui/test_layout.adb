with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Layout;
with Ada.Text_IO;
procedure Test_Layout is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel, Expanding : NAT.GUI.Panels.Panel_Type;
   A, B, C : NAT.GUI.Buttons.Button_Type;
begin
   begin
      Window.Begin_Update;
      raise Program_Error with "Unbound update accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   App.Create;
   begin
      A.Set_Expansion (True, False);
      raise Program_Error with "Unbound expansion accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   for Mode in NAT.GUI.Layout.Layout_Type loop
      Window.Create (App, "Layout", 480, 320);
      Panel.Create (Window, Expand => False);
      Expanding.Create (Window);
      Window.Begin_Update;
      Window.End_Update;
      Panel.Set_Layout (Mode, Padding => 16, Spacing => 8, Columns => 2);
      A.Create (Panel, "One");
      B.Create (Panel, "Two");
      C.Create (Panel, "Three");
      A.Set_Expansion (True, False);
      B.Set_Expansion (False, True);
      C.Set_Expansion (True, True);
      begin
         Panel.Set_Layout (Mode);
         raise Program_Error with "Layout accepted after children";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      Window.Show;
      A.Set_Expansion (False, False);
      A.Set_Expansion (True, False);
      Window.Begin_Update;
      Window.Begin_Update;
      B.Destroy;
      B.Create (Panel, "Replacement");
      B.Set_Expansion (True, True);
      Window.End_Update;
      Window.End_Update;
      Window.End_Update;
      Window.Begin_Update;
      Window.Destroy;
      if A.Is_Alive or B.Is_Alive or C.Is_Alive or Expanding.Is_Alive then raise Program_Error; end if;
   end loop;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Layout tests passed");
end Test_Layout;
