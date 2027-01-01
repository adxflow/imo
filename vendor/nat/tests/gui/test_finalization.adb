with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with Ada.Text_IO;
procedure Test_Finalization is
   Application : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button, First, Last : NAT.GUI.Buttons.Button_Type;
   Other_Panel : NAT.GUI.Panels.Panel_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;
begin
   Application.Create;
   declare
      Local_Window : NAT.GUI.Windows.Window_Type;
   begin
      Local_Window.Create (Application, "Local", 400, 300);
      Panel.Create (Local_Window);
      Button.Create (Panel, "Survivor");
   end;
   Check (not Panel.Is_Alive and not Button.Is_Alive,
          "Parent finalization did not invalidate descendants");
   Window.Create (Application, "Outer", 400, 300);
   Panel.Create (Window);
   declare
      Local_Button : NAT.GUI.Buttons.Button_Type;
   begin
      Local_Button.Create (Panel, "Local");
   end;
   Check (Panel.Is_Alive, "Child finalization destroyed parent");
   First.Create (Panel, "First");
   Button.Create (Panel, "Reused");
   Last.Create (Panel, "Last");
   Button.Destroy;
   Check (First.Is_Alive and Last.Is_Alive,
          "Middle child removal invalidated siblings");
   Other_Panel.Create (Window);
   Button.Create (Other_Panel, "Rebound");
   Panel.Destroy;
   Check (not First.Is_Alive and not Last.Is_Alive and Button.Is_Alive,
          "Parent destruction affected a rebound child");
   Other_Panel.Destroy;
   Check (not Button.Is_Alive, "Rebound child survived its new parent");
   Application.Destroy;
   declare
      Local_Application : NAT.GUI.Application.Application_Type;
   begin
      Local_Application.Create;
      Window.Create (Local_Application, "Local session", 400, 300);
   end;
   Check (not Window.Is_Alive, "Session finalization left window alive");
   Application.Create;
   Application.Destroy;
   Ada.Text_IO.Put_Line ("Finalization tests passed");
end Test_Finalization;
