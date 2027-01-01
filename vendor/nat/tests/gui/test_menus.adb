with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Menus;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with Ada.Text_IO;

procedure Test_Menus is
   App : NAT.GUI.Application.Application_Type;
   Window, Other_Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   Bar, Other_Bar : NAT.GUI.Menus.Menu_Bar_Type;
   File_Menu, Help_Menu : NAT.GUI.Menus.Menu_Type;
   Open_Item, Exit_Item, About_Item : NAT.GUI.Menus.Menu_Item_Type;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;
begin
   App.Create;
   begin
      Bar.Create (Window);
      raise Program_Error with "Unbound window accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Window.Create (App, "Menus", 400, 300);
   Other_Window.Create (App, "Other", 400, 300);
   Panel.Create (Window);
   Label.Create (Panel, "Content");
   Bar.Create (Window);
   begin
      Other_Bar.Create (Window);
      raise Program_Error with "Duplicate menu bar accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Check (not Other_Bar.Is_Alive, "Duplicate bar is alive");
   Other_Bar.Create (Other_Window);
   begin
      File_Menu.Create (Bar, "Bad" & Character'Val (0));
      raise Program_Error with "NUL in menu accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   File_Menu.Create (Bar, "File");
   Help_Menu.Create (Bar, "Help");
   begin
      Open_Item.Create (File_Menu, "Bad" & Character'Val (0));
      raise Program_Error with "NUL in item accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Open_Item.Create (File_Menu, "Open");
   File_Menu.Add_Separator;
   Exit_Item.Create (File_Menu, "Exit");
   About_Item.Create (Help_Menu, "About");
   Check (Bar.Is_Alive and File_Menu.Is_Alive and Open_Item.Is_Alive
          and Exit_Item.Is_Alive and About_Item.Is_Alive, "Creation failed");

   Open_Item.Destroy;
   Check (not Open_Item.Is_Alive and Exit_Item.Is_Alive, "Item destruction");
   Open_Item.Create (File_Menu, "Open again");
   File_Menu.Destroy;
   Check (not File_Menu.Is_Alive and not Open_Item.Is_Alive and not Exit_Item.Is_Alive
          and Help_Menu.Is_Alive and About_Item.Is_Alive, "Menu destruction");
   begin
      File_Menu.Add_Separator;
      raise Program_Error with "Unbound menu accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   File_Menu.Create (Bar, "File again");
   File_Menu.Add_Separator;
   Open_Item.Create (File_Menu, "Open");
   Bar.Destroy;
   Check (not Bar.Is_Alive and not File_Menu.Is_Alive and not Help_Menu.Is_Alive
          and not Open_Item.Is_Alive and not About_Item.Is_Alive, "Bar destruction");
   Check (Other_Bar.Is_Alive and Label.Is_Alive, "Unrelated widget destroyed");

   Bar.Create (Window);
   File_Menu.Create (Bar, "File");
   Open_Item.Create (File_Menu, "Open");
   Window.Destroy;
   Check (not Bar.Is_Alive and not File_Menu.Is_Alive and not Open_Item.Is_Alive
          and not Panel.Is_Alive and not Label.Is_Alive, "Window destruction");
   App.Destroy;
   Check (not Other_Window.Is_Alive and not Other_Bar.Is_Alive, "Application destruction");
   Ada.Text_IO.Put_Line ("Menu tests passed");
end Test_Menus;
