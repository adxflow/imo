with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Menus;
with NAT.GUI.Layout;

procedure Menus is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Status : NAT.GUI.Labels.Label_Type;

   type Action_Type is new NAT.GUI.Menus.Menu_Item_Type with record
      Action : Natural := 0;
   end record;
   overriding procedure On_Activate (Item : in out Action_Type);
   overriding procedure On_Activate (Item : in out Action_Type) is
   begin
      case Item.Action is
         when 1 => Status.Set_Text ("Open selected");
         when 2 => Status.Set_Text ("Save selected");
         when 3 => Window.Destroy;
         when others => Status.Set_Text ("NAT - Native Ada Toolkit");
      end case;
   end On_Activate;

   Menu_Bar : NAT.GUI.Menus.Menu_Bar_Type;
   File_Menu, Help_Menu : NAT.GUI.Menus.Menu_Type;
   Open_Item, Save_Item, Exit_Item, About_Item : Action_Type;
begin
   App.Create;
   Window.Create (App, "NAT - Menus", 480, 300);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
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
