with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Tabs;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Checkboxes;
with NAT.GUI.Layout;

procedure Tabs is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Status : NAT.GUI.Labels.Label_Type;

   type Notebook is new NAT.GUI.Tabs.Tab_Bar_Type with null record;
   overriding procedure On_Change (Item : in out Notebook);
   overriding procedure On_Change (Item : in out Notebook) is
   begin
      Status.Set_Text ("Selected tab:" & Natural'Image (Item.Get_Selected));
   end On_Change;

   Tab_Bar : Notebook;
   General, Settings : NAT.GUI.Tabs.Tab_Type;
   Name_Label, Settings_Label : NAT.GUI.Labels.Label_Type;
   Name : NAT.GUI.Entries.Entry_Type;
   Enabled : NAT.GUI.Checkboxes.Checkbox_Type;
begin
   App.Create;
   Window.Create (App, "NAT - Tabs", 500, 300);
   Tab_Bar.Create (Window);
   General.Create (Tab_Bar, "General");
   Settings.Create (Tab_Bar, "Settings");

   General.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Name_Label.Create (General, "Name");
   Name.Create (General, "");

   Settings.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Settings_Label.Create (Settings, "Application settings");
   Enabled.Create (Settings, "Enabled");

   -- Keep the status in a tab container, supported by all backends.
   Status.Create (General, "Selected tab: 1");
   Tab_Bar.Set_Selected (1);
   Window.Show;
   App.Run;
end Tabs;
