with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with Ada.Text_IO;
with Ada.Synchronous_Task_Control;
procedure Test_Ownership is
   Application, Other : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;
begin
   Application.Create;
   begin
      Other.Create;
      raise Program_Error with "Second session accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   Check (Application.Is_Alive, "Original session lost");
   Window.Create (Application, "Ownership", 400, 300);
   Panel.Create (Window);
   Button.Create (Panel, "Test");
   declare
      use Ada.Synchronous_Task_Control;
      Finished : Suspension_Object;
      Rejected : Boolean := False;
      task Worker;
      task body Worker is
      begin
         begin
            Button.Destroy;
         exception
            when NAT.GUI.GUI_Error => Rejected := True;
         end;
         Set_True (Finished);
      end Worker;
   begin
      Suspend_Until_True (Finished);
      Check (Rejected, "Foreign task destruction accepted");
   end;
   Check (Button.Is_Alive, "Foreign task changed widget");
   Application.Destroy;
   Other.Create;
   Other.Destroy;
   Ada.Text_IO.Put_Line ("Ownership tests passed");
end Test_Ownership;
