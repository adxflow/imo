with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Entries;
with NAT.GUI.Labels;
with NAT.GUI.Layout;
with NAT.GUI.Checkboxes;
with NAT.GUI.Selectors;
with NAT.GUI.Tables;
with NAT.GUI.Menus;

procedure Preview is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Heading, Status : NAT.GUI.Labels.Label_Type;
   function U (Text : String) return Unbounded_String renames To_Unbounded_String;

   type Name_Entry is new NAT.GUI.Entries.Entry_Type with null record;
   overriding procedure On_Change (Item : in out Name_Entry);

   Name : Name_Entry;

   overriding procedure On_Change (Item : in out Name_Entry) is
   begin
      Status.Set_Text ("Eingabe: " & Item.Get_Text);
   end On_Change;

   type Preview_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Preview_Button);

   overriding procedure On_Click (Item : in out Preview_Button) is
      pragma Unreferenced (Item);
   begin
      Status.Set_Text ("Hallo " & Name.Get_Text & "!");
   end On_Click;

   Button : Preview_Button;

   type Preview_Checkbox is new NAT.GUI.Checkboxes.Checkbox_Type with null record;
   overriding procedure On_Change (Item : in out Preview_Checkbox);
   overriding procedure On_Change (Item : in out Preview_Checkbox) is
   begin
      Status.Set_Text (if Item.Is_Checked then "Checkbox: aktiv" else "Checkbox: inaktiv");
   end On_Change;
   Checkbox : Preview_Checkbox;

   type Preview_Selector is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Preview_Selector);
   overriding procedure On_Change (Item : in out Preview_Selector) is
   begin
      Status.Set_Text ("Auswahl:" & Natural'Image (Item.Get_Selected));
   end On_Change;
   Selector : Preview_Selector;

   type Preview_Table is new NAT.GUI.Tables.Table_Type with null record;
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

   type Info_Item is new NAT.GUI.Menus.Menu_Item_Type with null record;
   overriding procedure On_Activate (Item : in out Info_Item);
   overriding procedure On_Activate (Item : in out Info_Item) is
      pragma Unreferenced (Item);
   begin
      Status.Set_Text ("Menü aktiviert");
   end On_Activate;
   type Exit_Item is new NAT.GUI.Menus.Menu_Item_Type with null record;
   overriding procedure On_Activate (Item : in out Exit_Item);
   overriding procedure On_Activate (Item : in out Exit_Item) is
      pragma Unreferenced (Item);
   begin
      App.Stop;
   end On_Activate;
   Bar : NAT.GUI.Menus.Menu_Bar_Type;
   File_Menu : NAT.GUI.Menus.Menu_Type;
   Info : Info_Item;
   Quit : Exit_Item;
begin
   App.Create;
   Window.Create (App, "NAT - GUI Preview", 720, 550);
   Bar.Create (Window);
   File_Menu.Create (Bar, "&Datei");
   Info.Create (File_Menu, "&Info");
   File_Menu.Add_Separator;
   Quit.Create (File_Menu, "&Beenden");
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
   Heading.Create (Panel, "NAT GUI - Name eingeben:");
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
      raise Program_Error with "GUI control initialization failed";
   end if;
   Name.Set_Text ("Grüße");
   if Name.Get_Text /= "Grüße" then
      raise Program_Error with "GUI Unicode text round-trip failed";
   end if;
   Name.Set_Text ("Ada");
   Window.Show;
   App.Run;
end Preview;
