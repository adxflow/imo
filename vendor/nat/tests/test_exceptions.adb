with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
with Ada.Text_IO;
procedure Test_Exceptions is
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
   begin
      Application.Run;
      raise Program_Error with "Unbound application ran";
   exception when NAT.GUI_Error => null;
   end;
   Application.Create;
   begin
      Button.Create (Panel, "Invalid");
      raise Program_Error with "Unbound parent accepted";
   exception when NAT.GUI_Error => null;
   end;
   Check (not Button.Is_Alive, "Failed create bound widget");
   Window.Create (Application, "Exceptions", 400, 300);
   Panel.Create (Window);
   Button.Create (Panel, "Valid");
   begin
      Button.Create (Panel, "Duplicate");
      raise Program_Error with "Duplicate accepted";
   exception when NAT.GUI_Error => null;
   end;
   Check (Button.Is_Alive, "Duplicate create lost original");
   Button.Destroy;
   begin
      Button.Show;
      raise Program_Error with "Destroyed widget shown";
   exception when NAT.GUI_Error => null;
   end;
   Button.Create (Panel, "Recovered");
   Check (Button.Is_Alive, "Recovery failed");
   Application.Destroy;
   Ada.Text_IO.Put_Line ("Exception tests passed");
end Test_Exceptions;
