with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Selectors;
with NAT.GUI.Layout;
procedure Selectors is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;

   type Country_Selector is new NAT.GUI.Selectors.Selector_Type with null record;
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
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Country.Create (Panel);
   Country.Add_Item ("Deutschland");
   Country.Add_Item ("China");
   Country.Add_Item ("Japan");
   Country.Set_Selected (1);
   Label.Create (Panel, "Selected:" & Natural'Image (Country.Get_Selected));
   Window.Show;
   App.Run;
end Selectors;
