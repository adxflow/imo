with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Layout;

procedure Win32_Preview is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Heading, Status : NAT.Labels.Label_Type;

   type Name_Entry is new NAT.Entries.Entry_Type with null record;
   overriding procedure On_Change (Item : in out Name_Entry);

   Name : Name_Entry;

   overriding procedure On_Change (Item : in out Name_Entry) is
   begin
      Status.Set_Text ("Eingabe: " & Item.Get_Text);
   end On_Change;

   type Preview_Button is new NAT.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Preview_Button);

   overriding procedure On_Click (Item : in out Preview_Button) is
      pragma Unreferenced (Item);
   begin
      Status.Set_Text ("Hallo " & Name.Get_Text & "!");
   end On_Click;

   Button : Preview_Button;
begin
   App.Create;
   Window.Create (App, "NAT - Native Win32", 550, 300);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Heading.Create (Panel, "NAT Win32 - Name eingeben:");
   Name.Create (Panel, "Ada");
   Button.Create (Panel, "Begrüßen");
   Status.Create (Panel, "Bereit");
   Name.Set_Text ("Grüße");
   if Name.Get_Text /= "Grüße" then
      raise Program_Error with "Win32 Unicode text round-trip failed";
   end if;
   Name.Set_Text ("Ada");
   Window.Show;
   App.Run;
end Win32_Preview;
