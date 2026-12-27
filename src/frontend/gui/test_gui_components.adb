with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with Test_GUI_Pages;

procedure Test_GUI_Components is
begin
   IMO.Application.Initialize;
   Test_GUI_Pages;
   IMO.Application.Shutdown;
   Put_Line ("PASS: test_gui_components");
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end Test_GUI_Components;
