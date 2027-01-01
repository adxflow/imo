with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Layout;
procedure Entries is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   type Name_Entry is new NAT.GUI.Entries.Entry_Type with null record;
   overriding procedure On_Change (Item : in out Name_Entry);
   overriding procedure On_Change (Item : in out Name_Entry) is
   begin
      Label.Set_Text ("Hello " & Item.Get_Text);
   end On_Change;
   Name : Name_Entry;
begin
   App.Create;
   Window.Create (App, "NAT - Entries", 400, 200);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Label.Create (Panel, "Enter your name");
   Name.Create (Panel);
   Window.Show;
   App.Run;
end Entries;
