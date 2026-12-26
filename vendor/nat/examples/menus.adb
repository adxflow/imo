with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Menus;
with NAT.Layout;

procedure Menus is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Status : NAT.Labels.Label_Type;

   type Action_Type is new NAT.Menus.Menu_Item_Type with record
      Action : Natural := 0;
   end record;
   overriding procedure On_Activate (Item : in out Action_Type);
   overriding procedure On_Activate (Item : in out Action_Type) is
   begin
      case Item.Action is
         when 1 => Status.Set_Text ("Open selected");
         when 2 => Status.Set_Text ("Save selected");
         when 3 => Window.Destroy;
         when others => Status.Set_Text ("NAT " & NAT.Version);
      end case;
   end On_Activate;

   Menu_Bar : NAT.Menus.Menu_Bar_Type;
   File_Menu, Help_Menu : NAT.Menus.Menu_Type;
   Open_Item, Save_Item, Exit_Item, About_Item : Action_Type;
begin
   App.Create;
   Window.Create (App, "NAT - Menus", 480, 300);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Status.Create (Panel, "Choose a menu item");

   Menu_Bar.Create (Window);
   File_Menu.Create (Menu_Bar, "File");
   Open_Item.Action := 1;
   Open_Item.Create (File_Menu, "Open");
   Save_Item.Action := 2;
   Save_Item.Create (File_Menu, "Save");
   File_Menu.Add_Separator;
   Exit_Item.Action := 3;
   Exit_Item.Create (File_Menu, "Exit");

   Help_Menu.Create (Menu_Bar, "Help");
   About_Item.Create (Help_Menu, "About");

   Window.Show;
   App.Run;
end Menus;
