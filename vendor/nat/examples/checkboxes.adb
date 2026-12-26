with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Checkboxes;
with NAT.Layout;
procedure Checkboxes is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;
   type Toggle is new NAT.Checkboxes.Checkbox_Type with null record;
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
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Box.Create (Panel, "Enabled");
   Label.Create (Panel, "Checked: FALSE");
   Window.Show;
   App.Run;
end Checkboxes;
