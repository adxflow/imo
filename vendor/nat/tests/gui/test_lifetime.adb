with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with Ada.Text_IO;
procedure Test_Lifetime is
   Application : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
   procedure Check (Condition : Boolean) is
   begin
      if not Condition then raise Program_Error with "Test failed"; end if;
   end Check;
begin
   Check (not Button.Is_Alive);
   Application.Create;
   Window.Create (Application, "Test", 800, 600);
   Panel.Create (Window);
   Button.Create (Panel, "Test");
   Check (Button.Is_Alive);
   begin
      Button.Create (Panel, "Duplicate");
      raise Program_Error with "Duplicate accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Window.Destroy;
   Check (not Window.Is_Alive and not Panel.Is_Alive and not Button.Is_Alive);
   Window.Destroy;
   begin
      Button.Create (Panel, "Invalid parent");
      raise Program_Error with "Invalid parent accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   for I in 1 .. 1000 loop
      Window.Create (Application, "Again", 800, 600);
      Panel.Create (Window);
      Button.Create (Panel, "Again");
      Window.Destroy;
   end loop;
   Window.Create (Application, "Scope", 800, 600);
   Panel.Create (Window);
   declare
      Local : NAT.GUI.Buttons.Button_Type;
   begin
      Local.Create (Panel, "Local");
   end;
   declare
      Other_Window : NAT.GUI.Windows.Window_Type;
   begin
      Other_Window.Create (Application, "Second window", 400, 300);
      Window.Destroy;
      Check (Other_Window.Is_Alive);
      Window.Create (Application, "Recreated", 800, 600);
      Application.Destroy;
      Check (not Other_Window.Is_Alive);
   end;
   Check (not Window.Is_Alive and not Panel.Is_Alive);
   Application.Create;
   Application.Destroy;
   Ada.Text_IO.Put_Line ("Lifetime tests passed");
end Test_Lifetime;
