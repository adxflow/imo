with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.Application;
with NAT.Panels;
with NAT.Layout;
with NAT.Labels;
with NAT.Buttons;
with NAT.Menus;
with NAT.Dialogs;
with NAT.Styles;
with GUI.Style; use GUI.Style;
with GUI.Overview;
with GUI.Properties;
with GUI.Buildings;
with GUI.Units;

package body GUI.Main is
   function Confirm_Delete (Message : String) return Boolean is
     (NAT.Dialogs.Confirm (Window, "Datensatz löschen", Message));

   function Text (Value : String) return Unbounded_String is (To_Unbounded_String (Value));

   function Image (Id : Id_Type) return String is
     (Ada.Strings.Fixed.Trim (Id_Type'Image (Id), Both));

   function Image (Value : Integer) return String is
     (Ada.Strings.Fixed.Trim (Integer'Image (Value), Both));

   function Area_Image (Value : IMO.Units.Area_Type) return String is
      Result : String := Ada.Strings.Fixed.Trim (IMO.Units.Area_Type'Image (Value), Both);
   begin
      for C of Result loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return Result;
   end Area_Image;

   function Parse_Area (Value : String) return IMO.Units.Area_Type is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      for C of S loop
         if C = ',' then C := '.'; end if;
      end loop;
      return IMO.Units.Area_Type'Value (S);
   end Parse_Area;

   function Property_Name (List : IMO.Properties.Property_List_Type;
                           Id : Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Property_Name;

   function Building_Name (List : IMO.Buildings.Building_List_Type;
                           Id : Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Building_Name;

   procedure Run is
      type Page_Kind is (Overview_Page, Property_Page, Building_Page, Unit_Page);
      subtype Entity_Kind is Page_Kind range Property_Page .. Unit_Page;

      function Page_Title (Kind : Page_Kind) return String is
        (case Kind is
            when Overview_Page => "Objektübersicht",
            when Property_Page => "Liegenschaften",
            when Building_Page => "Gebäude",
            when Unit_Page     => "Einheiten");

      App : NAT.Application.Application_Type;
      Header, Header_Spacer, Body_Panel, Sidebar, Page, Footer : NAT.Panels.Panel_Type;
      Brand, Header_Subtitle, Footer_Status, Nav_General, Nav_Data : NAT.Labels.Label_Type;
      Page_Heading, Page_Subtitle : NAT.Labels.Label_Type;
      Menu_Bar : NAT.Menus.Menu_Bar_Type;
      File_Menu, General_Menu, Data_Menu : NAT.Menus.Menu_Type;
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
         end case;
      end Refresh_Page;

      procedure Navigate (Kind : Page_Kind) is
      begin
         if Page.Is_Alive then
            if Current_Page = Kind then
               Refresh_Page (Kind);
               return;
            end if;
            Page.Destroy;
         end if;

         Current_Page := Kind;
         for Target in Page_Kind loop
            Navigation (Target).Set_Background
              (if Target = Kind then Selected_BG else Sidebar_BG);
            Navigation (Target).Set_Font_Weight
              (if Target = Kind then NAT.Styles.Bold else NAT.Styles.Normal);
         end loop;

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
                    else "Verwaltung der Einheiten"));
         Style_Label (Page_Subtitle, Muted);
         case Kind is
            when Overview_Page => GUI.Overview.Build (Page);
            when Property_Page => GUI.Properties.Build (Page);
            when Building_Page => GUI.Buildings.Build (Page);
            when Unit_Page => GUI.Units.Build (Page);
         end case;
         Body_Panel.Show;
      end Navigate;

      procedure Add_Navigation (Kind : Page_Kind) is
      begin
         Navigation (Kind).Kind := Kind;
         Navigation (Kind).Create
           (Sidebar, (case Kind is
               when Overview_Page => "▦   Übersicht",
               when Property_Page => "▤   Liegenschaften",
               when Building_Page => "⌂   Gebäude",
               when Unit_Page => "▧   Einheiten"));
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
         Menu_Items (Overview_Page).Kind := Overview_Page;
         Menu_Items (Overview_Page).Create (General_Menu, "Übersicht");
         for Kind in Entity_Kind loop
            Menu_Items (Kind).Kind := Kind;
            Menu_Items (Kind).Create (Data_Menu, Page_Title (Kind));
         end loop;
      end Build_Menu;
   begin
      IMO.Application.Initialize;
      App.Create;
      Window.Create (App, "ADX – Immobilienverwaltung", 1200, 850);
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
      if Window.Is_Alive then Window.Destroy; end if;
      IMO.Application.Shutdown;
   exception
      when others =>
         if Window.Is_Alive then Window.Destroy; end if;
         IMO.Application.Shutdown;
         raise;
   end Run;
end GUI.Main;
