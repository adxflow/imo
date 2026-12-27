with IMO.Application;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Layout;
with NAT.Labels;
with NAT.Buttons;
with NAT.Menus;
with NAT.Styles;
with GUI.Dialogs;
with GUI.Style; use GUI.Style;
with GUI.Overview;
with GUI.Properties;
with GUI.Buildings;
with GUI.Units;
with GUI.Metertypes;
with GUI.Building_Meters;
with GUI.Building_Meter_Readings;
with GUI.Unit_Meters;
with GUI.Unit_Meter_Readings;

package body GUI.Main is
   Window : aliased NAT.Windows.Window_Type;

   procedure Run is
      type Page_Kind is
        (Overview_Page, Property_Page, Building_Page, Unit_Page,
         Metertype_Page, Building_Meter_Page, Building_Meter_Reading_Page,
         Unit_Meter_Page, Unit_Meter_Reading_Page);
      subtype Entity_Kind is Page_Kind range Property_Page .. Unit_Page;
      subtype Consumption_Kind is Page_Kind range Metertype_Page .. Unit_Meter_Reading_Page;

      function Page_Title (Kind : Page_Kind) return String is
        (case Kind is
            when Overview_Page => "Objektübersicht",
            when Property_Page => "Liegenschaften",
            when Building_Page => "Gebäude",
            when Unit_Page     => "Einheiten",
            when Metertype_Page => "Zählertypen",
            when Building_Meter_Page => "Zähler Gebäude",
            when Building_Meter_Reading_Page => "Zählerstände Gebäude",
            when Unit_Meter_Page => "Zähler Einheiten",
            when Unit_Meter_Reading_Page => "Zählerstände Einheiten");

      App : NAT.Application.Application_Type;
      Header, Header_Spacer, Body_Panel, Sidebar, Page, Footer : NAT.Panels.Panel_Type;
      Brand, Header_Subtitle, Footer_Status, Nav_General, Nav_Data, Nav_Consumption : NAT.Labels.Label_Type;
      Page_Heading, Page_Subtitle : NAT.Labels.Label_Type;
      Menu_Bar : NAT.Menus.Menu_Bar_Type;
      File_Menu, General_Menu, Data_Menu, Consumption_Menu : NAT.Menus.Menu_Type;
      Current_Page : Page_Kind := Overview_Page;

      procedure Navigate (Kind : Page_Kind);

      type Navigation_Button is new NAT.Buttons.Button_Type with record
         Kind : Page_Kind := Overview_Page;
      end record;
      overriding procedure On_Click (Item : in out Navigation_Button);
      overriding procedure On_Click (Item : in out Navigation_Button) is
      begin
         Navigate (Item.Kind);
      end On_Click;
      Navigation : array (Page_Kind) of Navigation_Button;

      type Navigation_Menu_Item is new NAT.Menus.Menu_Item_Type with record
         Kind : Page_Kind := Overview_Page;
         Exit_Application : Boolean := False;
      end record;
      overriding procedure On_Activate (Item : in out Navigation_Menu_Item);
      overriding procedure On_Activate (Item : in out Navigation_Menu_Item) is
      begin
         if Item.Exit_Application then
            Window.Destroy;
         else
            Navigate (Item.Kind);
         end if;
      end On_Activate;
      Menu_Items : array (Page_Kind) of Navigation_Menu_Item;
      Exit_Item : Navigation_Menu_Item;

      procedure Refresh_Page (Kind : Page_Kind) is
      begin
         case Kind is
            when Overview_Page => GUI.Overview.Refresh;
            when Property_Page => GUI.Properties.Refresh;
            when Building_Page => GUI.Buildings.Refresh;
            when Unit_Page => GUI.Units.Refresh;
            when Metertype_Page => GUI.Metertypes.Refresh;
            when Building_Meter_Page => GUI.Building_Meters.Refresh;
            when Building_Meter_Reading_Page => GUI.Building_Meter_Readings.Refresh;
            when Unit_Meter_Page => GUI.Unit_Meters.Refresh;
            when Unit_Meter_Reading_Page => GUI.Unit_Meter_Readings.Refresh;
         end case;
      end Refresh_Page;

      procedure Change_Page (Kind : Page_Kind) is
      begin
         if Page.Is_Alive then
            if Current_Page = Kind then
               Refresh_Page (Kind);
               return;
            end if;
            Page.Destroy;
            Navigation (Current_Page).Set_Background (Sidebar_BG);
            Navigation (Current_Page).Set_Font_Weight (NAT.Styles.Normal);
         end if;

         Current_Page := Kind;
         Navigation (Kind).Set_Background (Selected_BG);
         Navigation (Kind).Set_Font_Weight (NAT.Styles.Bold);

         Page.Create (Body_Panel);
         Page.Set_Layout (NAT.Layout.Vertical, Padding => 24, Spacing => 12);
         Page.Set_Background (Canvas);
         Page_Heading.Create (Page, Page_Title (Kind));
         Page_Heading.Set_Font_Size (18);
         Page_Heading.Set_Font_Weight (NAT.Styles.Bold);
         Style_Label (Page_Heading, Navy);

         Page_Subtitle.Create
           (Page, (if Kind = Overview_Page then "Übersicht über alle gespeicherten Datensätze"
                    elsif Kind = Property_Page then "Verwaltung der Liegenschaften"
                    elsif Kind = Building_Page then "Verwaltung der Gebäude"
                    elsif Kind = Unit_Page then "Verwaltung der Einheiten"
                    else "Verbrauchserfassung"));
         Style_Label (Page_Subtitle, Muted);
         case Kind is
            when Overview_Page => GUI.Overview.Build (Page);
            when Property_Page => GUI.Properties.Build (Page);
            when Building_Page => GUI.Buildings.Build (Page);
            when Unit_Page => GUI.Units.Build (Page);
            when Metertype_Page => GUI.Metertypes.Build (Page);
            when Building_Meter_Page => GUI.Building_Meters.Build (Page);
            when Building_Meter_Reading_Page => GUI.Building_Meter_Readings.Build (Page);
            when Unit_Meter_Page => GUI.Unit_Meters.Build (Page);
            when Unit_Meter_Reading_Page => GUI.Unit_Meter_Readings.Build (Page);
         end case;
         Body_Panel.Show;
      end Change_Page;

      procedure Navigate (Kind : Page_Kind) is
      begin
         -- The initial page is constructed before the window is shown.
         if not Page.Is_Alive then
            Change_Page (Kind);
            return;
         end if;
         Window.Begin_Update;
         begin
            Change_Page (Kind);
         exception
            when others =>
               Window.End_Update;
               raise;
         end;
         Window.End_Update;
      end Navigate;

      procedure Add_Navigation (Kind : Page_Kind) is
      begin
         Navigation (Kind).Kind := Kind;
         Navigation (Kind).Create
           (Sidebar, (case Kind is
               when Overview_Page => "▦   Übersicht",
               when Property_Page => "▤   Liegenschaften",
               when Building_Page => "⌂   Gebäude",
               when Unit_Page => "▧   Einheiten",
               when Metertype_Page => "▤   Zählertypen",
               when Building_Meter_Page => "◴   Zähler Gebäude",
               when Building_Meter_Reading_Page => "▤   Zählerstände Gebäude",
               when Unit_Meter_Page => "◴   Zähler Einheiten",
               when Unit_Meter_Reading_Page => "▤   Zählerstände Einheiten"));
         Navigation (Kind).Set_Background (Sidebar_BG);
         Navigation (Kind).Set_Foreground (Navy);
         Navigation (Kind).Set_Native_Style (Nav_Style);
         Navigation (Kind).Set_Left_Aligned;
         Navigation (Kind).Set_Minimum_Size (0, 32);
      end Add_Navigation;

      procedure Build_Menu is
      begin
         Menu_Bar.Create (Window, At_Top => False);
         Menu_Bar.Set_Minimum_Size (0, 32);
         Menu_Bar.Set_Native_Style ("background-color: #ffffff; background-image: none; border-bottom: 1px solid #d5d9dc;");
         File_Menu.Create (Menu_Bar, "Datei");
         Exit_Item.Exit_Application := True;
         Exit_Item.Create (File_Menu, "Beenden");
         General_Menu.Create (Menu_Bar, "Allgemein");
         Data_Menu.Create (Menu_Bar, "Stammdaten");
         Consumption_Menu.Create (Menu_Bar, "Verbrauchserfassung");
         Menu_Items (Overview_Page).Kind := Overview_Page;
         Menu_Items (Overview_Page).Create (General_Menu, "Übersicht");
         for Kind in Entity_Kind loop
            Menu_Items (Kind).Kind := Kind;
            Menu_Items (Kind).Create (Data_Menu, Page_Title (Kind));
         end loop;
         for Kind in Consumption_Kind loop
            Menu_Items (Kind).Kind := Kind;
            Menu_Items (Kind).Create (Consumption_Menu, Page_Title (Kind));
         end loop;
      end Build_Menu;
   begin
      IMO.Application.Initialize;
      App.Create;
      Window.Create (App, "ADX – Immobilienverwaltung", 1200, 850);
      GUI.Dialogs.Set_Parent (Window'Access);
      Window.Set_Background (Canvas);

      Header.Create (Window, Expand => False);
      Header.Set_Layout (NAT.Layout.Horizontal, Padding => 14, Spacing => 12);
      Header.Set_Background (Navy);
      Header.Set_Minimum_Size (0, 50);
      Brand.Create (Header, "ADX | Immobilienverwaltung");
      Brand.Set_Font_Size (14);
      Brand.Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Brand, White);
      Header_Spacer.Create (Header);
      Header_Subtitle.Create (Header, "Hausverwaltung");
      Header_Subtitle.Set_Foreground ((217, 227, 236));

      Build_Menu;

      Body_Panel.Create (Window);
      Body_Panel.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 0);
      Body_Panel.Set_Background (Canvas);

      Sidebar.Create (Body_Panel, Expand => False);
      Sidebar.Set_Layout (NAT.Layout.Vertical, Padding => 10, Spacing => 5);
      Sidebar.Set_Background (Sidebar_BG);
      Sidebar.Set_Minimum_Size (250);
      Sidebar.Set_Native_Style ("border-right: 1px solid #d5d9dc;");
      Nav_General.Create (Sidebar, "ALLGEMEIN");
      Nav_General.Set_Font_Size (10);
      Nav_General.Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Nav_General, Muted);
      Add_Navigation (Overview_Page);

      Nav_Data.Create (Sidebar, "STAMMDATEN");
      Nav_Data.Set_Font_Size (10);
      Nav_Data.Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Nav_Data, Muted);
      for Kind in Entity_Kind loop
         Add_Navigation (Kind);
      end loop;

      Nav_Consumption.Create (Sidebar, "VERBRAUCHSERFASSUNG");
      Nav_Consumption.Set_Font_Size (10);
      Nav_Consumption.Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Nav_Consumption, Muted);
      for Kind in Consumption_Kind loop
         Add_Navigation (Kind);
      end loop;

      Footer.Create (Window, Expand => False);
      Footer.Set_Layout (NAT.Layout.Horizontal, Padding => 8, Spacing => 8);
      Footer.Set_Background (White);
      Footer.Set_Minimum_Size (0, 32);
      Footer.Set_Native_Style ("border-top: 1px solid #d5d9dc;");
      Footer_Status.Create (Footer, "● Lokale GUI bereit   |   Memory-Testbetrieb");
      Footer_Status.Set_Foreground (Green);

      Navigate (Overview_Page);
      Window.Show;
      App.Run;
      GUI.Dialogs.Set_Parent (null);
      if Window.Is_Alive then Window.Destroy; end if;
      IMO.Application.Shutdown;
   exception
      when others =>
         GUI.Dialogs.Set_Parent (null);
         if Window.Is_Alive then Window.Destroy; end if;
         IMO.Application.Shutdown;
         raise;
   end Run;
end GUI.Main;
