with Ada.Text_IO;
with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
procedure Test_Labels is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with "Label test failed: " & Context; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "Labels", 400, 200);
   Panel.Create (Window);
   begin
      Label.Create (Panel, "A" & Character'Val (0) & "B");
      raise Program_Error with "NUL in initial text accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   Check (not Label.Is_Alive, "failed creation must leave object unbound");
   Label.Create (Panel, "Hello & Ada");
   Check (Label.Get_Text = "Hello & Ada", "initial literal text");
   Label.Set_Text ("Updated");
   begin
      Label.Set_Text ("A" & Character'Val (0) & "B");
      raise Program_Error with "NUL in updated text accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   Check (Label.Get_Text = "Updated", "updated text");
   Label.Set_Text ("A && B & C");
   Check (Label.Get_Text = "A && B & C", "literal ampersands");
   Label.Set_Text ("");
   Check (Label.Get_Text = "", "empty text");
   Window.Destroy;
   Check (not Label.Is_Alive, "parent destruction");
   begin
      Label.Set_Text ("Invalid");
      raise Program_Error with "Dead label accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Label tests passed");
end Test_Labels;
