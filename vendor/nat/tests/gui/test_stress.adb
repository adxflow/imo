with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with Ada.Text_IO;
procedure Test_Stress is
   Application : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Buttons : array (1 .. 64) of NAT.GUI.Buttons.Button_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;
begin
   for Cycle in 1 .. 100 loop
      Application.Create;
      Window.Create (Application, "Stress", 400, 300);
      Panel.Create (Window);
      for Button of Buttons loop
         Button.Create (Panel, "Stress");
      end loop;
      for Index in Buttons'Range loop
         if Index mod 2 = 0 then
            Buttons (Index).Destroy;
         end if;
      end loop;
      for Index in Buttons'Range loop
         Check (Buttons (Index).Is_Alive = (Index mod 2 /= 0),
                "Incorrect widget state");
      end loop;
      Application.Destroy;
      for Button of Buttons loop
         Check (not Button.Is_Alive, "Widget survived session");
      end loop;
   end loop;
   Ada.Text_IO.Put_Line ("Stress tests passed");
end Test_Stress;
