with Ada.Characters.Handling;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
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
with GUI.Invoices;
with GUI.Tenants;
with GUI.Leases;
with GUI.Rents;
with GUI.Payments;
with GUI.Deposits;
with GUI.Billing;

package body GUI.Main is
   Window : aliased NAT.Windows.Window_Type;

   procedure Run (Storage_Status : String) is
      type Page_Kind is
        (Overview_Page, Property_Page, Building_Page, Unit_Page,
         Metertype_Page, Building_Meter_Page, Building_Meter_Reading_Page,
         Unit_Meter_Page, Unit_Meter_Reading_Page, Invoice_Page, Tenant_Page, Lease_Page,
         Rent_Page, Payment_Page, Deposit_Page, Billing_Page);
      type Section_Kind is (General_Section, Data_Section, Rental_Section, Consumption_Section, Finance_Section, Billing_Section);

      function Section_Title (Section : Section_Kind) return String is
        (case Section is
            when General_Section     => "Allgemein",
            when Data_Section        => "Stammdaten",
            when Rental_Section      => "Mietverwaltung",
            when Consumption_Section => "Verbrauchserfassung",
            when Finance_Section     => "Finanzen",
            when Billing_Section     => "Abrechnung");

      type Build_Handler is not null access procedure (Parent : in out NAT.Panels.Panel_Type);
      type Refresh_Handler is not null access procedure;

      type Page_Descriptor is record
         Section  : Section_Kind;
         Caption  : Unbounded_String;
         Heading  : Unbounded_String;
         Subtitle : Unbounded_String;
         Icon     : Unbounded_String;
         Build    : Build_Handler;
         Refresh  : Refresh_Handler;
      end record;

      function Describe
        (Section : Section_Kind;
         Caption, Subtitle, Icon : String;
         Build : Build_Handler;
         Refresh : Refresh_Handler;
         Heading : String := "") return Page_Descriptor is
        (Section  => Section,
         Caption  => To_Unbounded_String (Caption),
         Heading  => To_Unbounded_String ((if Heading = "" then Caption else Heading)),
         Subtitle => To_Unbounded_String (Subtitle),
         Icon     => To_Unbounded_String (Icon),
         Build    => Build,
         Refresh  => Refresh);

      -- One entry per page: both navigation surfaces use this table.
      Pages : constant array (Page_Kind) of Page_Descriptor :=
        (Overview_Page =>
           Describe (General_Section, "Übersicht",
                     "Übersicht über alle gespeicherten Datensätze", "▦",
                     GUI.Overview.Build'Access, GUI.Overview.Refresh'Access,
                     Heading => "Objektübersicht"),
         Property_Page =>
           Describe (Data_Section, "Liegenschaften", "Verwaltung der Liegenschaften", "▤",
                     GUI.Properties.Build'Access, GUI.Properties.Refresh'Access),
         Building_Page =>
           Describe (Data_Section, "Gebäude", "Verwaltung der Gebäude", "⌂",
                     GUI.Buildings.Build'Access, GUI.Buildings.Refresh'Access),
         Unit_Page =>
           Describe (Data_Section, "Einheiten", "Verwaltung der Einheiten", "▧",
                     GUI.Units.Build'Access, GUI.Units.Refresh'Access),
         Metertype_Page =>
           Describe (Consumption_Section, "Zählertypen", "Verbrauchserfassung", "▤",
                     GUI.Metertypes.Build'Access, GUI.Metertypes.Refresh'Access),
         Building_Meter_Page =>
           Describe (Consumption_Section, "Zähler Gebäude", "Verbrauchserfassung", "◴",
                     GUI.Building_Meters.Build'Access, GUI.Building_Meters.Refresh'Access),
         Building_Meter_Reading_Page =>
           Describe (Consumption_Section, "Zählerstände Gebäude", "Verbrauchserfassung", "▤",
                     GUI.Building_Meter_Readings.Build'Access, GUI.Building_Meter_Readings.Refresh'Access),
         Unit_Meter_Page =>
           Describe (Consumption_Section, "Zähler Einheiten", "Verbrauchserfassung", "◴",
                     GUI.Unit_Meters.Build'Access, GUI.Unit_Meters.Refresh'Access),
         Unit_Meter_Reading_Page =>
           Describe (Consumption_Section, "Zählerstände Einheiten", "Verbrauchserfassung", "▤",
                     GUI.Unit_Meter_Readings.Build'Access, GUI.Unit_Meter_Readings.Refresh'Access),
         Invoice_Page =>
           Describe (Finance_Section, "Rechnungen", "Erfassung und Verwaltung von Rechnungen", "▤",
                     GUI.Invoices.Build'Access, GUI.Invoices.Refresh'Access),
         Tenant_Page =>
           Describe (Rental_Section, "Mieter", "Verwaltung der Mieter", "▤",
                     GUI.Tenants.Build'Access, GUI.Tenants.Refresh'Access),
         Lease_Page =>
           Describe (Rental_Section, "Mietverträge", "Verwaltung der Mietverträge", "▤",
                     GUI.Leases.Build'Access, GUI.Leases.Refresh'Access),
         Rent_Page =>
           Describe (Rental_Section, "Mietforderungen", "Monatliche Soll-Mieten", "▤",
                     GUI.Rents.Build'Access, GUI.Rents.Refresh'Access),
         Payment_Page =>
           Describe (Finance_Section, "Zahlungen", "Erfassung geleisteter Mietzahlungen", "▤",
                     GUI.Payments.Build'Access, GUI.Payments.Refresh'Access),
         Deposit_Page =>
           Describe (Finance_Section, "Kautionen", "Einzahlungen und Rückzahlungen der Kaution", "▤",
                     GUI.Deposits.Build'Access, GUI.Deposits.Refresh'Access),
         Billing_Page =>
           Describe (Billing_Section, "Nebenkostenabrechnungen", "Erfassung der Abrechnungsergebnisse", "▤",
                     GUI.Billing.Build'Access, GUI.Billing.Refresh'Access));

      App : NAT.Application.Application_Type;
      Header, Header_Spacer, Body_Panel, Sidebar, Page, Footer : NAT.Panels.Panel_Type;
      Brand, Header_Subtitle, Footer_Status : NAT.Labels.Label_Type;
      Nav_Headings : array (Section_Kind) of NAT.Labels.Label_Type;
      Page_Heading, Page_Subtitle : NAT.Labels.Label_Type;
      Menu_Bar : NAT.Menus.Menu_Bar_Type;
      File_Menu : NAT.Menus.Menu_Type;
      Section_Menus : array (Section_Kind) of NAT.Menus.Menu_Type;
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

      procedure Change_Page (Kind : Page_Kind) is
      begin
         if Page.Is_Alive then
            if Current_Page = Kind then
               Pages (Kind).Refresh.all;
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
         Page_Heading.Create (Page, To_String (Pages (Kind).Heading));
         Page_Heading.Set_Font_Size (18);
         Page_Heading.Set_Font_Weight (NAT.Styles.Bold);
         Style_Label (Page_Heading, Navy);

         Page_Subtitle.Create (Page, To_String (Pages (Kind).Subtitle));
         Style_Label (Page_Subtitle, Muted);
         Pages (Kind).Build.all (Page);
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
           (Sidebar, To_String (Pages (Kind).Icon) & "   " & To_String (Pages (Kind).Caption));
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
         for Section in Section_Kind loop
            Section_Menus (Section).Create (Menu_Bar, Section_Title (Section));
            for Kind in Page_Kind loop
               if Pages (Kind).Section = Section then
                  Menu_Items (Kind).Kind := Kind;
                  Menu_Items (Kind).Create
                    (Section_Menus (Section), To_String (Pages (Kind).Caption));
               end if;
            end loop;
         end loop;
      end Build_Menu;
   begin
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
      for Section in Section_Kind loop
         Nav_Headings (Section).Create
           (Sidebar, Ada.Characters.Handling.To_Upper (Section_Title (Section)));
         Nav_Headings (Section).Set_Font_Size (10);
         Nav_Headings (Section).Set_Font_Weight (NAT.Styles.Bold);
         Style_Label (Nav_Headings (Section), Muted);
         for Kind in Page_Kind loop
            if Pages (Kind).Section = Section then
               Add_Navigation (Kind);
            end if;
         end loop;
      end loop;

      Footer.Create (Window, Expand => False);
      Footer.Set_Layout (NAT.Layout.Horizontal, Padding => 8, Spacing => 8);
      Footer.Set_Background (White);
      Footer.Set_Minimum_Size (0, 32);
      Footer.Set_Native_Style ("border-top: 1px solid #d5d9dc;");
      Footer_Status.Create (Footer, "● Lokale GUI bereit   |   " & Storage_Status);
      Footer_Status.Set_Foreground (Green);

      Navigate (Overview_Page);
      Window.Show;
      App.Run;
      GUI.Dialogs.Set_Parent (null);
      if Window.Is_Alive then Window.Destroy; end if;
   exception
      when others =>
         GUI.Dialogs.Set_Parent (null);
         if Window.Is_Alive then Window.Destroy; end if;
         raise;
   end Run;
end GUI.Main;
