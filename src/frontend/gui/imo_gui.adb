with Ada.Exceptions;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Types; use IMO.Types;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Layout;
with NAT.Labels;
with NAT.Buttons;
with NAT.Tables;
with NAT.Menus;
with NAT.Dialogs;
with NAT.Styles;
with IMO_GUI_Editors;

procedure IMO_GUI is
   package P renames IMO.Properties;
   package B renames IMO.Buildings;
   package U renames IMO.Units;
   package D renames NAT.Dialogs;

   function Text (Value : String) return Unbounded_String renames To_Unbounded_String;

   function Image (Id : Id_Type) return String is
     (Ada.Strings.Fixed.Trim (Id_Type'Image (Id), Both));

   function Image (Value : Integer) return String is
     (Ada.Strings.Fixed.Trim (Integer'Image (Value), Both));

   function Area_Image (Value : U.Area_Type) return String is
      Result : String := Ada.Strings.Fixed.Trim (U.Area_Type'Image (Value), Both);
   begin
      for C of Result loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return Result;
   end Area_Image;

   type Page_Kind is (Overview_Page, Property_Page, Building_Page, Unit_Page);
   subtype Entity_Kind is Page_Kind range Property_Page .. Unit_Page;
   type Metric_Kind is (Property_Count, Building_Count, Unit_Count, Total_Area);
   type Total_Area_Type is delta 0.01 digits 18;
   type Action_Kind is (New_Item, Edit_Item, Delete_Item, Reload);

   function Page_Title (Kind : Page_Kind) return String is
     (case Kind is
         when Overview_Page => "Objektübersicht",
         when Property_Page => "Liegenschaften",
         when Building_Page => "Gebäude",
         when Unit_Page     => "Einheiten");

   function Action_Title (Action : Action_Kind) return String is
     (case Action is
         when New_Item    => "Neu",
         when Edit_Item   => "Bearbeiten",
         when Delete_Item => "Löschen",
         when Reload      => "Aktualisieren");

   Navy       : constant NAT.Styles.Color_Type := (34, 52, 72);
   Canvas     : constant NAT.Styles.Color_Type := (234, 239, 242);
   White      : constant NAT.Styles.Color_Type := (255, 255, 255);
   Sidebar_BG : constant NAT.Styles.Color_Type := (247, 249, 250);
   Selected_BG : constant NAT.Styles.Color_Type := (219, 234, 248);
   Muted      : constant NAT.Styles.Color_Type := (93, 110, 125);
   Green      : constant NAT.Styles.Color_Type := (31, 119, 88);

   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Root, Header, Body_Panel, Sidebar, Page, Footer : NAT.Panels.Panel_Type;
   Brand, Footer_Status, Nav_General, Nav_Data : NAT.Labels.Label_Type;
   Page_Heading, Page_Subtitle : NAT.Labels.Label_Type;
   Menu_Bar : NAT.Menus.Menu_Bar_Type;
   File_Menu, General_Menu, Data_Menu : NAT.Menus.Menu_Type;
   Current_Page : Page_Kind := Overview_Page;

   Actions, Table_Card : NAT.Panels.Panel_Type;
   Status : NAT.Labels.Label_Type;

   Metric_Rows : array (1 .. 2) of NAT.Panels.Panel_Type;
   Metric_Cards : array (Metric_Kind) of NAT.Panels.Panel_Type;
   Metric_Names, Metric_Values : array (Metric_Kind) of NAT.Labels.Label_Type;
   Overview_Title : NAT.Labels.Label_Type;
   Overview_Table : NAT.Tables.Table_Type;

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

   Properties : P.Property_List_Type;
   Buildings : B.Building_List_Type;
   Units : U.Unit_List_Type;

   procedure Perform (Kind : Entity_Kind; Action : Action_Kind);

   type Entity_Table is new NAT.Tables.Table_Type with record
      Kind : Entity_Kind := Property_Page;
   end record;
   overriding procedure On_Activate (Item : in out Entity_Table);
   overriding procedure On_Activate (Item : in out Entity_Table) is
   begin
      Perform (Item.Kind, Edit_Item);
   end On_Activate;
   Table : Entity_Table;

   type Action_Button is new NAT.Buttons.Button_Type with record
      Kind : Entity_Kind := Property_Page;
      Action : Action_Kind := New_Item;
   end record;
   overriding procedure On_Click (Item : in out Action_Button);
   overriding procedure On_Click (Item : in out Action_Button) is
   begin
      Perform (Item.Kind, Item.Action);
   end On_Click;
   Buttons : array (Action_Kind) of Action_Button;

   function Property_Name (Id : Id_Type) return String is
   begin
      for Item of Properties loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Property_Name;

   function Building_Name (Id : Id_Type) return String is
   begin
      for Item of Buildings loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Building_Name;

   function Metric_Title (Kind : Metric_Kind) return String is
     (case Kind is
         when Property_Count => "Liegenschaften",
         when Building_Count => "Gebäude",
         when Unit_Count     => "Einheiten",
         when Total_Area     => "Gesamtfläche");

   function Format_Area (Value : Total_Area_Type) return String is
      Result : String :=
        Ada.Strings.Fixed.Trim (Total_Area_Type'Image (Value), Both);
   begin
      for C of Result loop
         if C = '.' then
            C := ',';
         end if;
      end loop;
      return Result & " m²";
   end Format_Area;

   procedure Refresh is
   begin
      Properties.Load;
      Buildings.Load;
      Units.Load;

      case Current_Page is
         when Overview_Page =>
            declare
               Area : Total_Area_Type := 0.0;
            begin
               Metric_Values (Property_Count).Set_Text (Image (Properties.Count));
               Metric_Values (Building_Count).Set_Text (Image (Buildings.Count));
               Metric_Values (Unit_Count).Set_Text (Image (Units.Count));
               Overview_Table.Clear;
               for Item of Units loop
                  Area := Area + Total_Area_Type (Item.Area);
                  Overview_Table.Add_Row
                    ((Item.Name, Text (Building_Name (Item.Building_Id)),
                      Text (Area_Image (Item.Area) & " m²"), Text (Image (Item.Floor))));
               end loop;
               Metric_Values (Total_Area).Set_Text (Format_Area (Area));
            end;
         when Property_Page =>
            Table.Clear;
            for Item of Properties loop
               Table.Add_Row ((Text (Image (Item.Id)), Item.Name));
            end loop;
            Status.Set_Text (Image (Properties.Count) & " Liegenschaften");
         when Building_Page =>
            Table.Clear;
            for Item of Buildings loop
               Table.Add_Row
                 ((Text (Image (Item.Id)), Item.Name,
                   Text (Property_Name (Item.Property_Id)), Item.Street,
                   Item.Postal_Code, Item.City));
            end loop;
            Status.Set_Text (Image (Buildings.Count) & " Gebäude");
         when Unit_Page =>
            Table.Clear;
            for Item of Units loop
               Table.Add_Row
                 ((Text (Image (Item.Id)), Item.Name,
                   Text (Building_Name (Item.Building_Id)),
                   Text (Area_Image (Item.Area)), Text (Image (Item.Floor))));
            end loop;
            Status.Set_Text (Image (Units.Count) & " Einheiten");
      end case;
   end Refresh;

   function Selected_Id (Kind : Entity_Kind) return Id_Type is
      Row : constant Natural := Table.Selected_Row;
   begin
      -- Resolve the row through the detached list, not the displayed text.
      if Row = 0 then
         return No_Id;
      end if;
      case Kind is
         when Property_Page =>
            if Row <= Properties.Count then
               return Properties.Element (Positive (Row)).Id;
            end if;
         when Building_Page =>
            if Row <= Buildings.Count then
               return Buildings.Element (Positive (Row)).Id;
            end if;
         when Unit_Page =>
            if Row <= Units.Count then
               return Units.Element (Positive (Row)).Id;
            end if;
      end case;
      return No_Id;
   end Selected_Id;

   procedure Delete_Entity (Kind : Entity_Kind; Id : Id_Type) is
   begin
      case Kind is
         when Property_Page =>
            declare
               Item : P.Property_Type;
            begin
               Item.Open (Id);
               Item.Delete;
            end;
         when Building_Page =>
            declare
               Item : B.Building_Type;
            begin
               Item.Open (Id);
               Item.Delete;
            end;
         when Unit_Page =>
            declare
               Item : U.Unit_Type;
            begin
               Item.Open (Id);
               Item.Delete;
            end;
      end case;
   end Delete_Entity;

   procedure Perform (Kind : Entity_Kind; Action : Action_Kind) is
      Id : Id_Type := No_Id;
      Changed : Boolean := False;
   begin
      if Action = Reload then
         Refresh;
         return;
      end if;

      if Action /= New_Item then
         Id := Selected_Id (Kind);
         if Id = No_Id then
            D.Message (Window, Page_Title (Kind), "Bitte einen Datensatz auswählen.", D.Warning);
            return;
         end if;
      end if;

      if Action = Delete_Item then
         if D.Confirm (Window, "Datensatz löschen",
              Page_Title (Kind) & ": Datensatz #" & Image (Id) & " wirklich löschen?")
         then
            Delete_Entity (Kind, Id);
            Changed := True;
         end if;
      else
         Changed :=
           (case Kind is
               when Property_Page => IMO_GUI_Editors.Edit_Property (Window, Id),
               when Building_Page => IMO_GUI_Editors.Edit_Building (Window, Id),
               when Unit_Page     => IMO_GUI_Editors.Edit_Unit (Window, Id));
      end if;

      if Changed then
         Refresh;
      end if;
   exception
      when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
         D.Message (Window, "Vorgang fehlgeschlagen",
                    Ada.Exceptions.Exception_Message (E), D.Error);
   end Perform;

   procedure Create_Metric (Kind : Metric_Kind; Row : Positive) is
   begin
      Metric_Cards (Kind).Create (Metric_Rows (Row));
      Metric_Cards (Kind).Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 6);
      Metric_Cards (Kind).Set_Background (White);
      Metric_Names (Kind).Create (Metric_Cards (Kind), Metric_Title (Kind));
      Metric_Names (Kind).Set_Foreground (Muted);
      Metric_Values (Kind).Create (Metric_Cards (Kind), "0");
      Metric_Values (Kind).Set_Font_Size (24);
      Metric_Values (Kind).Set_Font_Weight (NAT.Styles.Bold);
      Metric_Values (Kind).Set_Foreground (Navy);
   end Create_Metric;

   procedure Build_Overview is
   begin
      for Row in Metric_Rows'Range loop
         Metric_Rows (Row).Create (Page, Expand => False);
         Metric_Rows (Row).Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 12);
      end loop;
      Create_Metric (Property_Count, 1);
      Create_Metric (Building_Count, 1);
      Create_Metric (Unit_Count, 2);
      Create_Metric (Total_Area, 2);

      Table_Card.Create (Page);
      Table_Card.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
      Table_Card.Set_Background (White);
      Overview_Title.Create (Table_Card, "Einheitenübersicht");
      Overview_Title.Set_Font_Weight (NAT.Styles.Bold);
      Overview_Title.Set_Foreground (Navy);
      Overview_Table.Create (Table_Card);
      Overview_Table.Add_Column ("Einheit", 240);
      Overview_Table.Add_Column ("Gebäude", 240);
      Overview_Table.Add_Column ("Fläche", 150);
      Overview_Table.Add_Column ("Geschoss", 100);
   end Build_Overview;

   procedure Build_Page (Kind : Entity_Kind) is
   begin
      Actions.Create (Page, Expand => False);
      Actions.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      for Action in Action_Kind loop
         Buttons (Action).Kind := Kind;
         Buttons (Action).Action := Action;
         Buttons (Action).Create (Actions, Action_Title (Action));
         if Action = New_Item then
            Buttons (Action).Set_Background (Navy);
            Buttons (Action).Set_Foreground (White);
         end if;
      end loop;

      Table_Card.Create (Page);
      Table_Card.Set_Layout (NAT.Layout.Vertical, Padding => 12, Spacing => 8);
      Table_Card.Set_Background (White);
      Table.Kind := Kind;
      Table.Create (Table_Card);
      Table.Add_Column ("ID", 75);
      Table.Add_Column ("Name", 200);
      case Kind is
         when Property_Page => null;
         when Building_Page =>
            Table.Add_Column ("Liegenschaft", 185);
            Table.Add_Column ("Straße", 180);
            Table.Add_Column ("PLZ", 85);
            Table.Add_Column ("Ort", 145);
         when Unit_Page =>
            Table.Add_Column ("Gebäude", 230);
            Table.Add_Column ("Fläche (m²)", 130);
            Table.Add_Column ("Geschoss", 100);
      end case;
      Status.Create (Table_Card);
      Status.Set_Foreground (Muted);
   end Build_Page;

   procedure Navigate (Kind : Page_Kind) is
   begin
      if Page.Is_Alive then
         if Current_Page = Kind then
            Refresh;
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
      Page_Heading.Set_Font_Size (21);
      Page_Heading.Set_Font_Weight (NAT.Styles.Bold);
      Page_Heading.Set_Foreground (Navy);

      Page_Subtitle.Create
        (Page, (if Kind = Overview_Page then "Übersicht über alle gespeicherten Datensätze"
                 else "Datensätze verwalten"));
      Page_Subtitle.Set_Foreground (Muted);

      if Kind = Overview_Page then
         Build_Overview;
      else
         Build_Page (Kind);
      end if;
      Refresh;
      Body_Panel.Show;
   end Navigate;

   procedure Add_Navigation (Kind : Page_Kind) is
   begin
      Navigation (Kind).Kind := Kind;
      Navigation (Kind).Create
        (Sidebar, (if Kind = Overview_Page then "Übersicht" else Page_Title (Kind)));
      Navigation (Kind).Set_Background (Sidebar_BG);
      Navigation (Kind).Set_Foreground (Navy);
   end Add_Navigation;

   procedure Build_Menu is
   begin
      Menu_Bar.Create (Window);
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
   Root.Create (Window);
   Root.Set_Layout (NAT.Layout.Vertical, Padding => 0, Spacing => 0);
   Root.Set_Background (Canvas);

   Header.Create (Root, Expand => False);
   Header.Set_Layout (NAT.Layout.Horizontal, Padding => 16, Spacing => 12);
   Header.Set_Background (Navy);
   Brand.Create (Header, "ADX | Immobilienverwaltung");
   Brand.Set_Font_Size (16);
   Brand.Set_Font_Weight (NAT.Styles.Bold);
   Brand.Set_Background (Navy);
   Brand.Set_Foreground (White);

   Build_Menu;

   Body_Panel.Create (Root);
   Body_Panel.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 0);
   Body_Panel.Set_Background (Canvas);

   Sidebar.Create (Body_Panel, Expand => False);
   Sidebar.Set_Layout (NAT.Layout.Vertical, Padding => 14, Spacing => 8);
   Sidebar.Set_Background (Sidebar_BG);
   Nav_General.Create (Sidebar, "ALLGEMEIN");
   Nav_General.Set_Font_Size (10);
   Nav_General.Set_Font_Weight (NAT.Styles.Bold);
   Nav_General.Set_Foreground (Muted);
   Add_Navigation (Overview_Page);

   Nav_Data.Create (Sidebar, "STAMMDATEN");
   Nav_Data.Set_Font_Size (10);
   Nav_Data.Set_Font_Weight (NAT.Styles.Bold);
   Nav_Data.Set_Foreground (Muted);
   for Kind in Entity_Kind loop
      Add_Navigation (Kind);
   end loop;

   Footer.Create (Root, Expand => False);
   Footer.Set_Layout (NAT.Layout.Horizontal, Padding => 8, Spacing => 8);
   Footer.Set_Background (White);
   Footer_Status.Create (Footer, "Lokale GUI bereit  |  Memory-Testbetrieb");
   Footer_Status.Set_Foreground (Green);

   Navigate (Overview_Page);
   Window.Show;
   App.Run;
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_GUI;
