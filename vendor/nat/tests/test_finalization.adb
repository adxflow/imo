with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
with Ada.Text_IO;
procedure Test_Finalization is
   Application : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Button : NAT.Buttons.Button_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;
begin
   Application.Create;
   declare
      Local_Window : NAT.Windows.Window_Type;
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
      Local_Button : NAT.Buttons.Button_Type;
   begin
      Local_Button.Create (Panel, "Local");
   end;
   Check (Panel.Is_Alive, "Child finalization destroyed parent");
   Button.Create (Panel, "Reused");
   Application.Destroy;
   declare
      Local_Application : NAT.Application.Application_Type;
   begin
      Local_Application.Create;
      Window.Create (Local_Application, "Local session", 400, 300);
   end;
   Check (not Window.Is_Alive, "Session finalization left window alive");
   Application.Create;
   Application.Destroy;
   Ada.Text_IO.Put_Line ("Finalization tests passed");
end Test_Finalization;
