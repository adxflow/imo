with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Selectors;
with NAT.Layout;
procedure Selectors is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;

   type Country_Selector is new NAT.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Country_Selector);
   overriding procedure On_Change (Item : in out Country_Selector) is
   begin
      Label.Set_Text ("Selected:" & Natural'Image (Item.Get_Selected));
   end On_Change;

   Country : Country_Selector;
begin
   App.Create;
   Window.Create (App, "NAT - Selectors", 400, 200);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Country.Create (Panel);
   Country.Add_Item ("Deutschland");
   Country.Add_Item ("China");
   Country.Add_Item ("Japan");
   Country.Set_Selected (1);
   Label.Create (Panel, "Selected:" & Natural'Image (Country.Get_Selected));
   Window.Show;
   App.Run;
end Selectors;
