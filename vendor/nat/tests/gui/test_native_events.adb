with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with Ada.Text_IO;
with Ada.Exceptions;
procedure Test_Native_Events is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Handler_Failure : exception;
   type Action_Type is (Remove_Self, Remove_Parent, Fail);
   type Test_Button is new NAT.GUI.Buttons.Button_Type with record
      Action : Action_Type := Remove_Self;
      Count : Natural := 0;
   end record;
   overriding procedure On_Click (Item : in out Test_Button);
   overriding procedure On_Click (Item : in out Test_Button) is
   begin
      Item.Count := Item.Count + 1;
      case Item.Action is
         when Remove_Self => Item.Destroy;
         when Remove_Parent => Window.Destroy;
         when Fail => raise Handler_Failure with "Native handler test";
      end case;
   end On_Click;
   Button : Test_Button;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;
begin
   App.Create;
   for Action in Action_Type loop
      Window.Create (App, Action_Type'Image (Action), 480, 240);
      Panel.Create (Window);
      Button.Action := Action;
      Button.Count := 0;
      Button.Create (Panel, Action_Type'Image (Action));
      Window.Show;
      Ada.Text_IO.Put_Line ("Click " & Action_Type'Image (Action));
      if Action = Remove_Self then
         Ada.Text_IO.Put_Line ("Then close the window using the title bar.");
      end if;
      begin
         App.Run;
         Check (Action /= Fail, "Expected handler exception");
      exception
         when E : Handler_Failure =>
            Check (Action = Fail and Ada.Exceptions.Exception_Message (E) = "Native handler test", "Unexpected handler exception");
      end;
      Check (Button.Count = 1, Action_Type'Image (Action) & ": expected one click, got" & Natural'Image (Button.Count));
      case Action is
         when Remove_Self => Check (not Button.Is_Alive and Window.Is_Alive, "Self destruction state");
         when Remove_Parent => Check (not Button.Is_Alive and not Window.Is_Alive, "Parent destruction state");
         when Fail => Check (Button.Is_Alive, "Handler failure invalidated button");
      end case;
      Window.Destroy;
      Ada.Text_IO.Put_Line (Action_Type'Image (Action) & " passed");
   end loop;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Native event tests passed");
end Test_Native_Events;
