with NAT.Application;
with NAT.Windows;
with NAT.Tabs;
with NAT.Labels;
with NAT.Entries;
with NAT.Checkboxes;
with NAT.Layout;

procedure Tabs is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Status : NAT.Labels.Label_Type;

   type Notebook is new NAT.Tabs.Tab_Bar_Type with null record;
   overriding procedure On_Change (Item : in out Notebook);
   overriding procedure On_Change (Item : in out Notebook) is
   begin
      Status.Set_Text ("Selected tab:" & Natural'Image (Item.Get_Selected));
   end On_Change;

   Tab_Bar : Notebook;
   General, Settings : NAT.Tabs.Tab_Type;
   Name_Label, Settings_Label : NAT.Labels.Label_Type;
   Name : NAT.Entries.Entry_Type;
   Enabled : NAT.Checkboxes.Checkbox_Type;
begin
   App.Create;
   Window.Create (App, "NAT - Tabs", 500, 300);
   Tab_Bar.Create (Window);
   General.Create (Tab_Bar, "General");
   Settings.Create (Tab_Bar, "Settings");

   General.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Name_Label.Create (General, "Name");
   Name.Create (General, "");

   Settings.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Settings_Label.Create (Settings, "Application settings");
   Enabled.Create (Settings, "Enabled");

   -- Keep the status in a tab container, supported by all backends.
   Status.Create (General, "Selected tab: 1");
   Tab_Bar.Set_Selected (1);
   Window.Show;
   App.Run;
end Tabs;
