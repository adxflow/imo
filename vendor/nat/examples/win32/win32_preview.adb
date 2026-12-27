with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Buttons;
with NAT.Entries;
with NAT.Labels;
with NAT.Layout;
with NAT.Checkboxes;
with NAT.Selectors;
with NAT.Tables;
with NAT.Menus;

procedure Win32_Preview is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Heading, Status : NAT.Labels.Label_Type;
   function U (Text : String) return Unbounded_String renames To_Unbounded_String;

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

   type Preview_Checkbox is new NAT.Checkboxes.Checkbox_Type with null record;
   overriding procedure On_Change (Item : in out Preview_Checkbox);
   overriding procedure On_Change (Item : in out Preview_Checkbox) is
   begin
      Status.Set_Text (if Item.Is_Checked then "Checkbox: aktiv" else "Checkbox: inaktiv");
   end On_Change;
   Checkbox : Preview_Checkbox;

   type Preview_Selector is new NAT.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Preview_Selector);
   overriding procedure On_Change (Item : in out Preview_Selector) is
   begin
      Status.Set_Text ("Auswahl:" & Natural'Image (Item.Get_Selected));
   end On_Change;
   Selector : Preview_Selector;

   type Preview_Table is new NAT.Tables.Table_Type with null record;
   overriding procedure On_Select (Item : in out Preview_Table);
   overriding procedure On_Activate (Item : in out Preview_Table);
   overriding procedure On_Select (Item : in out Preview_Table) is
   begin
      Status.Set_Text ("Zeile:" & Natural'Image (Item.Selected_Row));
   end On_Select;
   overriding procedure On_Activate (Item : in out Preview_Table) is
   begin
      if Item.Selected_Row /= 0 then
         Status.Set_Text ("Aktiviert: " & Item.Get_Cell (Item.Selected_Row, 1));
      end if;
   end On_Activate;
   Table : Preview_Table;

   type Info_Item is new NAT.Menus.Menu_Item_Type with null record;
   overriding procedure On_Activate (Item : in out Info_Item);
   overriding procedure On_Activate (Item : in out Info_Item) is
      pragma Unreferenced (Item);
   begin
      Status.Set_Text ("Natives Windows-Menü aktiviert");
   end On_Activate;
   type Exit_Item is new NAT.Menus.Menu_Item_Type with null record;
   overriding procedure On_Activate (Item : in out Exit_Item);
   overriding procedure On_Activate (Item : in out Exit_Item) is
      pragma Unreferenced (Item);
   begin
      Window.Destroy;
   end On_Activate;
   Bar : NAT.Menus.Menu_Bar_Type;
   File_Menu : NAT.Menus.Menu_Type;
   Info : Info_Item;
   Quit : Exit_Item;
begin
   App.Create;
   Window.Create (App, "NAT - Native Win32", 720, 550);
   Bar.Create (Window);
   File_Menu.Create (Bar, "&Datei");
   Info.Create (File_Menu, "&Info");
   File_Menu.Add_Separator;
   Quit.Create (File_Menu, "&Beenden");
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
   Heading.Create (Panel, "NAT Win32 - Name eingeben:");
   Name.Create (Panel, "Ada");
   Button.Create (Panel, "Begrüßen");
   Checkbox.Create (Panel, "Aktiv", Checked => True);
   Selector.Create (Panel);
   Selector.Add_Item ("Deutschland");
   Selector.Add_Item ("Frankreich");
   Selector.Add_Item ("Schweiz");
   Selector.Set_Selected (1);
   Table.Create (Panel);
   Table.Add_Column ("Stadt", 220);
   Table.Add_Column ("Land", 220);
   Table.Add_Row ((U ("Freiburg"), U ("Deutschland")));
   Table.Add_Row ((U ("Paris"), U ("Frankreich")));
   Table.Add_Row ((U ("Zürich"), U ("Schweiz")));
   Status.Create (Panel, "Bereit");
   if not Checkbox.Is_Checked or else Selector.Get_Selected /= 1
     or else Table.Get_Cell (3, 1) /= "Zürich" then
      raise Program_Error with "Win32 control initialization failed";
   end if;
   Name.Set_Text ("Grüße");
   if Name.Get_Text /= "Grüße" then
      raise Program_Error with "Win32 Unicode text round-trip failed";
   end if;
   Name.Set_Text ("Ada");
   Window.Show;
   App.Run;
end Win32_Preview;
