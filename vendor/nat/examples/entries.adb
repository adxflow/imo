with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Entries;
with NAT.Layout;
procedure Entries is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;
   type Name_Entry is new NAT.Entries.Entry_Type with null record;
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
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Label.Create (Panel, "Enter your name");
   Name.Create (Panel);
   Window.Show;
   App.Run;
end Entries;
