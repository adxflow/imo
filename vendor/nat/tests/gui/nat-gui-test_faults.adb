with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Styles;
with NAT.GUI.Backend.Selected;
with System;
with Ada.Text_IO;
procedure NAT.GUI.Test_Faults is
   package Mock renames NAT.GUI.Backend.Selected;
   use type Mock.Style_Data;
   Application : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
   procedure Reenter (Target : System.Address) is
      pragma Unreferenced (Target);
   begin
      Window.Destroy;
   end Reenter;
   procedure Check (Condition : Boolean) is
   begin
      if not Condition then raise Program_Error with "Fault test failed"; end if;
   end Check;
begin
   Mock.Inject (Mock.Create_Failure);
   begin
      Application.Create;
      raise Program_Error with "Create failure not raised";
   exception when GUI_Error => null;
   end;
   Check (not Application.Is_Alive and Mock.Live_Count = 0);
   Application.Create;
   Window.Create (Application, "Faults", 400, 300);
   Panel.Create (Window);
   Mock.Inject (Mock.Create_Failure);
   begin
      Button.Create (Panel, "Failure");
      raise Program_Error with "Create failure not raised";
   exception when GUI_Error => null;
   end;
   Check (not Button.Is_Alive and Mock.Live_Count = 3);
   Mock.Inject (Mock.Reentrant_Create, Reenter'Unrestricted_Access);
   begin
      Button.Create (Panel, "Reentrant");
      raise Program_Error with "Reentrant create accepted";
   exception when GUI_Error => null;
   end;
   Check (not Button.Is_Alive and Mock.Live_Count = 3);
   Button.Create (Panel, "Valid");
   Check (Mock.Last_Handle in Mock.Object_Handle);
   Button.Set_Background ((1, 2, 3));
   Button.Set_Foreground ((250, 251, 252));
   Button.Set_Font_Size (18);
   Button.Set_Font_Weight (NAT.GUI.Styles.Bold);
   Button.Set_Font_Size (20);
   Check (Mock.Style_Of (Mock.Last_Handle) =
          ((1, 2, 3), (250, 251, 252), 20, NAT.GUI.Backend.Bold));
   Check (Mock.Style_Count = 1);
   Mock.Inject (Mock.Destroy_Failure);
   begin
      Window.Destroy;
      raise Program_Error with "Destroy failure not raised";
   exception when GUI_Error => null;
   end;
   Check (Window.Is_Alive and Panel.Is_Alive and Button.Is_Alive);
   Check (Mock.Live_Count = 4);
   Mock.Inject (Mock.Reentrant_Destroy, Reenter'Unrestricted_Access);
   begin
      Window.Destroy;
      raise Program_Error with "Reentrant destroy accepted";
   exception when GUI_Error => null;
   end;
   Check (Window.Is_Alive and Panel.Is_Alive and Button.Is_Alive);
   Check (Mock.Live_Count = 4);
   Application.Destroy;
   Check (Mock.Live_Count = 0 and not Button.Is_Alive and Mock.Style_Count = 0);
   Application.Create;
   Application.Destroy;
   Check (Mock.Live_Count = 0);
   Ada.Text_IO.Put_Line ("Fault injection tests passed");
end NAT.GUI.Test_Faults;
