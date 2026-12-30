with IMO.Application;
with GUI.Main;

procedure GUI_Main is
begin
   IMO.Application.Initialize;
   GUI.Main.Run ("SQLite-Testbetrieb (Arbeitsspeicher)");
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end GUI_Main;
