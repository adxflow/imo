with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Checkboxes;
with NAT.GUI.Layout;
procedure Checkboxes is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   type Toggle is new NAT.GUI.Checkboxes.Checkbox_Type with null record;
   overriding procedure On_Change (Item : in out Toggle);
   overriding procedure On_Change (Item : in out Toggle) is
   begin
      Label.Set_Text ("Checked: " & Boolean'Image (Item.Is_Checked));
   end On_Change;
   Box : Toggle;
begin
   App.Create;
   Window.Create (App, "NAT - Checkboxes", 400, 200);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Box.Create (Panel, "Enabled");
   Label.Create (Panel, "Checked: FALSE");
   Window.Show;
   App.Run;
end Checkboxes;
