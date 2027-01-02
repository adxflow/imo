with Ada.Characters.Handling;
with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Layout;
with NAT.GUI.Labels;
with NAT.GUI.Buttons;
with NAT.GUI.Menus;
with NAT.GUI.Styles;
with IMO.GUI.Components.Dialog;
with IMO.GUI.Icon;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;
with IMO.GUI.Overview;
with IMO.GUI.Properties;
with IMO.GUI.Buildings;
with IMO.GUI.Units;
with IMO.GUI.Metertypes;
with IMO.GUI.Building_Meters;
with IMO.GUI.Building_Meter_Readings;
with IMO.GUI.Unit_Meters;
with IMO.GUI.Unit_Meter_Readings;
with IMO.GUI.Invoices;
with IMO.GUI.Tenants;
with IMO.GUI.Leases;
with IMO.GUI.Rents;
with IMO.GUI.Payments;
with IMO.GUI.Billing;
with IMO.GUI.Bank_Accounts;
with IMO.GUI.Bank_Transactions;
with IMO.GUI.Bank_Import;
with IMO.Bank_Transactions;

package body IMO.GUI.Main is
   Window : aliased NAT.GUI.Windows.Window_Type;

   procedure Run (Storage_Status : String) is
      type Page_Kind is
        (Overview_Page, Property_Page, Building_Page, Unit_Page,
         Metertype_Page, Building_Meter_Page, Building_Meter_Reading_Page,
         Unit_Meter_Page, Unit_Meter_Reading_Page, Invoice_Page, Tenant_Page, Lease_Page,
         Rent_Page, Payment_Page, Billing_Page, Bank_Accounts_Page, Bank_Transactions_Page, Bank_Import_Page);
      type Section_Kind is (General_Section, Data_Section, Rental_Section, Consumption_Section, Finance_Section, Billing_Section, Bank_Section);

      function Section_Title (Section : Section_Kind) return String is
        (case Section is
            when General_Section     => "Allgemein",
            when Data_Section        => "Stammdaten",
            when Rental_Section      => "Mietverwaltung",
            when Consumption_Section => "Verbrauchserfassung",
            when Finance_Section     => "Finanzen",
            when Billing_Section     => "Abrechnung",
            when Bank_Section        => "Bankwesen");

      type Build_Handler is not null access procedure (Parent : in out NAT.GUI.Panels.Panel_Type);
      type Refresh_Handler is not null access procedure;

      -- The shell owns the window and modal requests. The bank page owns
      -- the selected source, table and button placement.
      type Bank_Request_Button is new NAT.GUI.Buttons.Button_Type with record
         For_Payment : Boolean := False;
      end record;
      overriding procedure On_Click (Item : in out Bank_Request_Button);
      New_Invoice_Button, New_Payment_Button : Bank_Request_Button;

      procedure Build_Bank_Transactions (Parent : in out NAT.GUI.Panels.Panel_Type) is
      begin
         New_Payment_Button.For_Payment := True;
         IMO.GUI.Bank_Transactions.Build (Parent, New_Invoice_Button, New_Payment_Button);
      end Build_Bank_Transactions;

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
                     "Übersicht über alle gespeicherten Datensätze", "layout-dashboard",
                     IMO.GUI.Overview.Build'Access, IMO.GUI.Overview.Refresh'Access,
                     Heading => "Objektübersicht"),
         Property_Page =>
           Describe (Data_Section, "Liegenschaften", "Verwaltung der Liegenschaften", "building",
                     IMO.GUI.Properties.Build'Access, IMO.GUI.Properties.Refresh'Access),
         Building_Page =>
           Describe (Data_Section, "Gebäude", "Verwaltung der Gebäude", "building",
                     IMO.GUI.Buildings.Build'Access, IMO.GUI.Buildings.Refresh'Access),
         Unit_Page =>
           Describe (Data_Section, "Einheiten", "Verwaltung der Einheiten", "house",
                     IMO.GUI.Units.Build'Access, IMO.GUI.Units.Refresh'Access),
         Metertype_Page =>
           Describe (Consumption_Section, "Zählertypen", "Verbrauchserfassung", "list",
                     IMO.GUI.Metertypes.Build'Access, IMO.GUI.Metertypes.Refresh'Access),
         Building_Meter_Page =>
           Describe (Consumption_Section, "Zähler Gebäude", "Verbrauchserfassung", "meter",
                     IMO.GUI.Building_Meters.Build'Access, IMO.GUI.Building_Meters.Refresh'Access),
         Building_Meter_Reading_Page =>
           Describe (Consumption_Section, "Zählerstände Gebäude", "Verbrauchserfassung", "clipboard-list",
                     IMO.GUI.Building_Meter_Readings.Build'Access, IMO.GUI.Building_Meter_Readings.Refresh'Access),
         Unit_Meter_Page =>
           Describe (Consumption_Section, "Zähler Einheiten", "Verbrauchserfassung", "meter",
                     IMO.GUI.Unit_Meters.Build'Access, IMO.GUI.Unit_Meters.Refresh'Access),
         Unit_Meter_Reading_Page =>
           Describe (Consumption_Section, "Zählerstände Einheiten", "Verbrauchserfassung", "clipboard-list",
                     IMO.GUI.Unit_Meter_Readings.Build'Access, IMO.GUI.Unit_Meter_Readings.Refresh'Access),
         Invoice_Page =>
           Describe (Finance_Section, "Rechnungen", "Erfassung und Verwaltung von Rechnungen", "receipt",
                     IMO.GUI.Invoices.Build'Access, IMO.GUI.Invoices.Refresh'Access),
         Tenant_Page =>
           Describe (Rental_Section, "Mieter", "Verwaltung der Mieter", "users",
                     IMO.GUI.Tenants.Build'Access, IMO.GUI.Tenants.Refresh'Access),
         Lease_Page =>
           Describe (Rental_Section, "Mietverträge", "Verwaltung der Mietverträge", "file-text",
                     IMO.GUI.Leases.Build'Access, IMO.GUI.Leases.Refresh'Access),
         Rent_Page =>
           Describe (Rental_Section, "Mietforderungen", "Monatliche Soll-Mieten", "file-check",
                     IMO.GUI.Rents.Build'Access, IMO.GUI.Rents.Refresh'Access),
         Payment_Page =>
           Describe (Finance_Section, "Zahlungen", "Erfassung geleisteter Mietzahlungen", "wallet",
                     IMO.GUI.Payments.Build'Access, IMO.GUI.Payments.Refresh'Access),
         Billing_Page =>
           Describe (Billing_Section, "Nebenkostenabrechnungen", "Erfassung der Abrechnungsergebnisse", "calculator",
                     IMO.GUI.Billing.Build'Access, IMO.GUI.Billing.Refresh'Access),
         Bank_Accounts_Page =>
           Describe (Bank_Section, "Bankkonten", "Verwaltung der Bankkonten", "wallet",
                     IMO.GUI.Bank_Accounts.Build'Access, IMO.GUI.Bank_Accounts.Refresh'Access),
         Bank_Transactions_Page =>
           Describe (Bank_Section, "Kontoumsätze", "Gebuchte Kontoumsätze", "list",
                     Build_Bank_Transactions'Access, IMO.GUI.Bank_Transactions.Refresh'Access),
         Bank_Import_Page =>
           Describe (Bank_Section, "Umsatzimport", "Import von Kontoumsätzen", "file-check",
                     IMO.GUI.Bank_Import.Build'Access, IMO.GUI.Bank_Import.Refresh'Access));

      App : NAT.GUI.Application.Application_Type;
      Header, Header_Spacer, Body_Panel, Sidebar, Page, Footer : NAT.GUI.Panels.Panel_Type;
      Brand, Header_Subtitle, Footer_Status : NAT.GUI.Labels.Label_Type;
      Nav_Headings : array (Section_Kind) of NAT.GUI.Labels.Label_Type;
      Page_Heading, Page_Subtitle : NAT.GUI.Labels.Label_Type;
      Menu_Bar : NAT.GUI.Menus.Menu_Bar_Type;
      File_Menu : NAT.GUI.Menus.Menu_Type;
      Section_Menus : array (Section_Kind) of NAT.GUI.Menus.Menu_Type;
      Current_Page : Page_Kind := Overview_Page;

      procedure Navigate (Kind : Page_Kind);

      type Navigation_Button is new NAT.GUI.Buttons.Button_Type with record
         Kind : Page_Kind := Overview_Page;
      end record;
      overriding procedure On_Click (Item : in out Navigation_Button);
      overriding procedure On_Click (Item : in out Navigation_Button) is
      begin
         Navigate (Item.Kind);
      end On_Click;
      Navigation : array (Page_Kind) of Navigation_Button;

      type Navigation_Menu_Item is new NAT.GUI.Menus.Menu_Item_Type with record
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
            Navigation (Current_Page).Set_Font_Weight (NAT.GUI.Styles.Normal);
         end if;

         Current_Page := Kind;
         Navigation (Kind).Set_Background (Selected_BG);
         Navigation (Kind).Set_Font_Weight (NAT.GUI.Styles.Bold);

         Page.Create (Body_Panel);
         Page.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 24, Spacing => 12);
         Page.Set_Background (Canvas);
         Page_Heading.Create (Page, To_String (Pages (Kind).Heading));
         Page_Heading.Set_Font_Size (18);
         Page_Heading.Set_Font_Weight (NAT.GUI.Styles.Bold);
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

      overriding procedure On_Click (Item : in out Bank_Request_Button) is
         Source : IMO.Bank_Transactions.Bank_Transaction_Record_Type;
         Saved : Boolean;
      begin
         Source :=
           (if Item.For_Payment then IMO.GUI.Bank_Transactions.Selected_Payment_Source
            else IMO.GUI.Bank_Transactions.Selected_Invoice_Source);
         Saved :=
           (if Item.For_Payment then IMO.GUI.Payments.Create_From_Bank_Transaction (Window, Source)
            else IMO.GUI.Invoices.Create_From_Bank_Transaction (Window, Source));
         if Saved then
            IMO.GUI.Bank_Transactions.Assignment_Saved;
         end if;
      exception
         when E : others =>
            IMO.GUI.Bank_Transactions.Show_Assignment_Error (Ada.Exceptions.Exception_Message (E));
      end On_Click;

      procedure Add_Navigation (Kind : Page_Kind) is
      begin
         Navigation (Kind).Kind := Kind;
         Navigation (Kind).Create
           (Sidebar, To_String (Pages (Kind).Caption));
         Navigation (Kind).Set_Background (Sidebar_BG);
         Navigation (Kind).Set_Foreground (Navy);
         Navigation (Kind).Set_Text_Alignment (NAT.GUI.Styles.Left);
         Navigation (Kind).Set_Icon (IMO.GUI.Icon.Get_Icon (To_String (Pages (Kind).Icon)));
         Navigation (Kind).Set_Minimum_Size (0, 32);
      end Add_Navigation;

      procedure Build_Menu is
      begin
         Menu_Bar.Create (Window);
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
      IMO.GUI.Components.Dialog.Set_Parent (Window'Access);
      Window.Set_Background (Canvas);

      Header.Create (Window, Expand => False);
      Header.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 14, Spacing => 12);
      Header.Set_Background (Navy);
      Header.Set_Minimum_Size (0, 50);
      Brand.Create (Header, "ADX | Immobilienverwaltung");
      Brand.Set_Font_Size (14);
      Brand.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Style_Label (Brand, White);
      Header_Spacer.Create (Header);
      Header_Subtitle.Create (Header, "Hausverwaltung");
      Header_Subtitle.Set_Foreground ((217, 227, 236));

      Build_Menu;

      Body_Panel.Create (Window);
      Body_Panel.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 0);
      Body_Panel.Set_Background (Canvas);

      Sidebar.Create (Body_Panel, Expand => False);
      Sidebar.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 10, Spacing => 5);
      Sidebar.Set_Background (Sidebar_BG);
      Sidebar.Set_Minimum_Size (250);
      for Section in Section_Kind loop
         Nav_Headings (Section).Create
           (Sidebar, Ada.Characters.Handling.To_Upper (Section_Title (Section)));
         Nav_Headings (Section).Set_Font_Size (10);
         Nav_Headings (Section).Set_Font_Weight (NAT.GUI.Styles.Bold);
         Style_Label (Nav_Headings (Section), Muted);
         for Kind in Page_Kind loop
            if Pages (Kind).Section = Section then
               Add_Navigation (Kind);
            end if;
         end loop;
      end loop;

      Footer.Create (Window, Expand => False);
      Footer.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 8, Spacing => 8);
      Footer.Set_Background (White);
      Footer.Set_Minimum_Size (0, 32);
      Footer_Status.Create (Footer, "● Lokale GUI bereit   |   " & Storage_Status);
      Footer_Status.Set_Foreground (Green);

      Navigate (Overview_Page);
      Window.Show;
      App.Run;
      IMO.GUI.Components.Dialog.Set_Parent (null);
      if Window.Is_Alive then Window.Destroy; end if;
   exception
      when others =>
         IMO.GUI.Components.Dialog.Set_Parent (null);
         if Window.Is_Alive then Window.Destroy; end if;
         raise;
   end Run;
end IMO.GUI.Main;
