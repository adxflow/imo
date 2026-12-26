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
with NAT.Entries;
with NAT.Selectors;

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
   type Action_Kind is (New_Item, Save_Item, Delete_Item);
   type Field_Kind is (Name_Field, Street_Field, Postal_Field, City_Field, Area_Field, Floor_Field);

   function Page_Title (Kind : Page_Kind) return String is
     (case Kind is
         when Overview_Page => "Objektübersicht",
         when Property_Page => "Liegenschaften",
         when Building_Page => "Gebäude",
         when Unit_Page     => "Einheiten");

   function Action_Title (Action : Action_Kind) return String is
     (case Action is
         when New_Item    => "+ Neu",
         when Save_Item   => "Speichern",
         when Delete_Item => "Löschen");

   Navy       : constant NAT.Styles.Color_Type := (34, 52, 72);
   Canvas     : constant NAT.Styles.Color_Type := (234, 239, 242);
   White      : constant NAT.Styles.Color_Type := (255, 255, 255);
   Sidebar_BG : constant NAT.Styles.Color_Type := (247, 249, 250);
   Selected_BG : constant NAT.Styles.Color_Type := (219, 234, 248);
   Muted      : constant NAT.Styles.Color_Type := (93, 110, 125);
   Green      : constant NAT.Styles.Color_Type := (31, 119, 88);

   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Header, Header_Spacer, Body_Panel, Sidebar, Page, Footer : NAT.Panels.Panel_Type;
   Brand, Header_Subtitle, Footer_Status, Nav_General, Nav_Data : NAT.Labels.Label_Type;
   Page_Heading, Page_Subtitle : NAT.Labels.Label_Type;
   Menu_Bar : NAT.Menus.Menu_Bar_Type;
   File_Menu, General_Menu, Data_Menu : NAT.Menus.Menu_Type;
   Current_Page : Page_Kind := Overview_Page;

   Actions, Table_Card, Editor_Card, Editor_Top, Editor_Spacer, Fields, Parent_Field : NAT.Panels.Panel_Type;
   Field_Panels : array (Field_Kind) of NAT.Panels.Panel_Type;
   Field_Labels : array (Field_Kind) of NAT.Labels.Label_Type;
   Inputs : array (Field_Kind) of NAT.Entries.Entry_Type;
   Parent_Label, Editor_Heading, Status : NAT.Labels.Label_Type;
   Parent_Selector : NAT.Selectors.Selector_Type;
   Editor_Id : Id_Type := No_Id;

   Card_Style : constant String :=
     "border: 1px solid #d5d9dc; border-radius: 6px;";
   Nav_Style : constant String :=
     "border: none; box-shadow: none; background-image: none; border-radius: 3px;"
     & " padding: 6px 12px; min-height: 20px;";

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
   procedure Load_Form (Kind : Entity_Kind);

   type Entity_Table is new NAT.Tables.Table_Type with record
      Kind : Entity_Kind := Property_Page;
   end record;
   overriding procedure On_Select (Item : in out Entity_Table);
   overriding procedure On_Activate (Item : in out Entity_Table);

   overriding procedure On_Select (Item : in out Entity_Table) is
   begin
      Load_Form (Item.Kind);
   end On_Select;
   overriding procedure On_Activate (Item : in out Entity_Table) is
   begin
      Load_Form (Item.Kind);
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
         when Building_Page =>
            Table.Clear;
            for Item of Buildings loop
               Table.Add_Row
                 ((Text (Image (Item.Id)), Item.Name,
                   Text (Property_Name (Item.Property_Id)), Item.Street,
                   Item.Postal_Code, Item.City));
            end loop;
         when Unit_Page =>
            Table.Clear;
            for Item of Units loop
               Table.Add_Row
                 ((Text (Image (Item.Id)), Item.Name,
                   Text (Building_Name (Item.Building_Id)),
                   Text (Area_Image (Item.Area)), Text (Image (Item.Floor))));
            end loop;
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

   function Entity_Name (Kind : Entity_Kind) return String is
     (case Kind is
         when Property_Page => "Liegenschaft",
         when Building_Page => "Gebäude",
         when Unit_Page => "Einheit");

   function New_Title (Kind : Entity_Kind) return String is
     (case Kind is
         when Property_Page => "Neue Liegenschaft",
         when Building_Page => "Neues Gebäude",
         when Unit_Page => "Neue Einheit");

   procedure Reset_Form (Kind : Entity_Kind) is
   begin
      Editor_Id := No_Id;
      Editor_Heading.Set_Text (New_Title (Kind));
      Table.Select_Row (0);
      for Field in Field_Kind loop
         if Inputs (Field).Is_Alive then
            Inputs (Field).Set_Text (if Field = Floor_Field then "0" else "");
         end if;
      end loop;
      if Parent_Selector.Is_Alive then
         Parent_Selector.Set_Selected
           (if Kind = Building_Page and then Properties.Count = 1 then 1
            elsif Kind = Unit_Page and then Buildings.Count = 1 then 1 else 0);
      end if;
      Status.Set_Text ("");
   end Reset_Form;

   procedure Load_Form (Kind : Entity_Kind) is
      Row : constant Natural := Table.Selected_Row;
      Id  : constant Id_Type := Selected_Id (Kind);
   begin
      if Id = No_Id then
         Reset_Form (Kind);
         return;
      end if;
      Editor_Id := Id;
      Editor_Heading.Set_Text (Entity_Name (Kind) & " #" & Image (Id));
      Status.Set_Text ("");
      case Kind is
         when Property_Page =>
            Inputs (Name_Field).Set_Text (To_String (Properties.Element (Positive (Row)).Name));
         when Building_Page =>
            declare
               Item : constant B.Building_Record_Type := Buildings.Element (Positive (Row));
            begin
               Inputs (Name_Field).Set_Text (To_String (Item.Name));
               Inputs (Street_Field).Set_Text (To_String (Item.Street));
               Inputs (Postal_Field).Set_Text (To_String (Item.Postal_Code));
               Inputs (City_Field).Set_Text (To_String (Item.City));
               Parent_Selector.Set_Selected (0);
               for I in 1 .. Properties.Count loop
                  if Properties.Element (Positive (I)).Id = Item.Property_Id then
                     Parent_Selector.Set_Selected (I);
                     exit;
                  end if;
               end loop;
            end;
         when Unit_Page =>
            declare
               Item : constant U.Unit_Record_Type := Units.Element (Positive (Row));
            begin
               Inputs (Name_Field).Set_Text (To_String (Item.Name));
               Inputs (Area_Field).Set_Text (Area_Image (Item.Area));
               Inputs (Floor_Field).Set_Text (Image (Item.Floor));
               Parent_Selector.Set_Selected (0);
               for I in 1 .. Buildings.Count loop
                  if Buildings.Element (Positive (I)).Id = Item.Building_Id then
                     Parent_Selector.Set_Selected (I);
                     exit;
                  end if;
               end loop;
            end;
      end case;
   end Load_Form;

   function Parse_Area (Value : String) return U.Area_Type is
      S : String := Ada.Strings.Fixed.Trim (Value, Both);
   begin
      for C of S loop
         if C = ',' then C := '.'; end if;
      end loop;
      return U.Area_Type'Value (S);
   end Parse_Area;

   procedure Save_Entity (Kind : Entity_Kind) is
      Parent_Row : Natural;
   begin
      case Kind is
         when Property_Page =>
            declare
               Item : P.Property_Type;
            begin
               if Editor_Id = No_Id then Item.Create; else Item.Open (Editor_Id); end if;
               Item.Set_Name (Inputs (Name_Field).Get_Text);
               Item.Save;
            end;
         when Building_Page =>
            Parent_Row := Parent_Selector.Get_Selected;
            if Parent_Row = 0 or else Parent_Row > Properties.Count then
               raise IMO.Data_Error with "Bitte eine Liegenschaft auswählen.";
            end if;
            declare
               Item : B.Building_Type;
               Id : constant Id_Type := Properties.Element (Positive (Parent_Row)).Id;
               Parent : P.Property_Type;
            begin
               if Editor_Id = No_Id then
                  Parent.Open (Id);
                  Item.Create (Parent);
               else
                  Item.Open (Editor_Id);
                  if Item.Get_Property_Id /= Id then
                     raise IMO.Data_Error with "Die Liegenschaft eines bestehenden Gebäudes kann nicht geändert werden.";
                  end if;
               end if;
               Item.Set_Name (Inputs (Name_Field).Get_Text);
               Item.Set_Street (Inputs (Street_Field).Get_Text);
               Item.Set_Postal_Code (Inputs (Postal_Field).Get_Text);
               Item.Set_City (Inputs (City_Field).Get_Text);
               Item.Save;
            end;
         when Unit_Page =>
            Parent_Row := Parent_Selector.Get_Selected;
            if Parent_Row = 0 or else Parent_Row > Buildings.Count then
               raise IMO.Data_Error with "Bitte ein Gebäude auswählen.";
            end if;
            declare
               Item : U.Unit_Type;
               Id : constant Id_Type := Buildings.Element (Positive (Parent_Row)).Id;
               Parent : B.Building_Type;
               Area : constant U.Area_Type := Parse_Area (Inputs (Area_Field).Get_Text);
               Floor : constant Integer := Integer'Value (Inputs (Floor_Field).Get_Text);
            begin
               if Editor_Id = No_Id then
                  Parent.Open (Id);
                  Item.Create (Parent);
               else
                  Item.Open (Editor_Id);
                  if Item.Get_Building_Id /= Id then
                     raise IMO.Data_Error with "Das Gebäude einer bestehenden Einheit kann nicht geändert werden.";
                  end if;
               end if;
               Item.Set_Name (Inputs (Name_Field).Get_Text);
               Item.Set_Area (Area);
               Item.Set_Floor (Floor);
               Item.Save;
            end;
      end case;
   end Save_Entity;

   procedure Perform (Kind : Entity_Kind; Action : Action_Kind) is
   begin
      case Action is
         when New_Item =>
            Reset_Form (Kind);
         when Save_Item =>
            Save_Entity (Kind);
            Refresh;
            Reset_Form (Kind);
            Status.Set_Text ("Gespeichert.");
         when Delete_Item =>
            if Editor_Id = No_Id then
               Status.Set_Text ("Bitte einen Datensatz auswählen.");
               return;
            end if;
            if D.Confirm (Window, "Datensatz löschen",
              Entity_Name (Kind) & " #" & Image (Editor_Id) & " wirklich löschen?")
            then
               Delete_Entity (Kind, Editor_Id);
               Refresh;
               Reset_Form (Kind);
               Status.Set_Text ("Gelöscht.");
            end if;
      end case;
   exception
      when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
         Status.Set_Text (Ada.Exceptions.Exception_Message (E));
      when Constraint_Error =>
         Status.Set_Text ("Bitte gültige Eingabewerte verwenden.");
   end Perform;

   procedure Style_Card (Item : in out NAT.Panels.Panel_Type) is
   begin
      Item.Set_Background (White);
      Item.Set_Native_Style (Card_Style);
   end Style_Card;

   procedure Style_Label (Item : in out NAT.Labels.Label_Type; Color : NAT.Styles.Color_Type) is
   begin
      Item.Set_Left_Aligned;
      Item.Set_Foreground (Color);
   end Style_Label;

   procedure Style_Table (Item : in out NAT.Tables.Table_Type'Class) is
   begin
      Item.Set_Background (White);
      Item.Set_Foreground (Navy);
      Item.Set_Native_Style
        ("* { border: none; background-image: none; } "
         & "*:selected { background-color: #b9d7ee; color: #223448; }");
   end Style_Table;

   procedure Create_Metric (Kind : Metric_Kind; Row : Positive) is
   begin
      Metric_Cards (Kind).Create (Metric_Rows (Row));
      Metric_Cards (Kind).Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 6);
      Style_Card (Metric_Cards (Kind));
      Metric_Names (Kind).Create (Metric_Cards (Kind), Metric_Title (Kind));
      Style_Label (Metric_Names (Kind), Muted);
      Metric_Values (Kind).Create (Metric_Cards (Kind), "0");
      Metric_Values (Kind).Set_Font_Size (24);
      Metric_Values (Kind).Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Metric_Values (Kind), Navy);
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
      Style_Card (Table_Card);
      Overview_Title.Create (Table_Card, "Einheitenübersicht");
      Overview_Title.Set_Font_Weight (NAT.Styles.Bold);
      Style_Label (Overview_Title, Navy);
      Overview_Table.Create (Table_Card);
      Style_Table (Overview_Table);
      Overview_Table.Add_Column ("Einheit", 240);
      Overview_Table.Add_Column ("Gebäude", 240);
      Overview_Table.Add_Column ("Fläche", 150);
      Overview_Table.Add_Column ("Geschoss", 100);
   end Build_Overview;

   procedure Add_Field (Field : Field_Kind; Caption : String) is
   begin
      Field_Panels (Field).Create (Fields);
      Field_Panels (Field).Set_Layout (NAT.Layout.Vertical, Padding => 0, Spacing => 3);
      Field_Labels (Field).Create (Field_Panels (Field), Caption);
      Style_Label (Field_Labels (Field), Muted);
      Inputs (Field).Create (Field_Panels (Field));
   end Add_Field;

   procedure Build_Editor (Kind : Entity_Kind) is
   begin
      Editor_Card.Create (Page, Expand => False);
      Editor_Card.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Editor_Card);
      Editor_Top.Create (Editor_Card, Expand => False);
      Editor_Top.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      Editor_Heading.Create (Editor_Top, New_Title (Kind));
      Style_Label (Editor_Heading, Navy);
      Editor_Heading.Set_Font_Weight (NAT.Styles.Bold);
      Editor_Spacer.Create (Editor_Top);
      Buttons (New_Item).Kind := Kind;
      Buttons (New_Item).Action := New_Item;
      Buttons (New_Item).Create (Editor_Top, Action_Title (New_Item));

      Fields.Create (Editor_Card, Expand => False);
      Fields.Set_Layout (NAT.Layout.Grid, Padding => 0, Spacing => 10, Columns => 2);

      if Kind /= Property_Page then
         Parent_Field.Create (Fields);
         Parent_Field.Set_Layout (NAT.Layout.Vertical, Padding => 0, Spacing => 3);
         Parent_Label.Create (Parent_Field, (if Kind = Building_Page then "Liegenschaft" else "Gebäude"));
         Style_Label (Parent_Label, Muted);
         Parent_Selector.Create (Parent_Field);
         if Kind = Building_Page then
            for Item of Properties loop
               Parent_Selector.Add_Item (To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
            end loop;
         else
            for Item of Buildings loop
               Parent_Selector.Add_Item (To_String (Item.Name) & " (#" & Image (Item.Id) & ")");
            end loop;
         end if;
      end if;
      Add_Field (Name_Field, "Bezeichnung");
      case Kind is
         when Property_Page => null;
         when Building_Page =>
            Add_Field (Street_Field, "Straße");
            Add_Field (Postal_Field, "Postleitzahl");
            Add_Field (City_Field, "Ort");
         when Unit_Page =>
            Add_Field (Area_Field, "Fläche (m²)");
            Add_Field (Floor_Field, "Geschoss");
      end case;

      Actions.Create (Editor_Card, Expand => False);
      Actions.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      for Action in Save_Item .. Delete_Item loop
         Buttons (Action).Kind := Kind;
         Buttons (Action).Action := Action;
         Buttons (Action).Create (Actions, Action_Title (Action));
      end loop;
      Buttons (Save_Item).Set_Background ((41, 90, 130));
      Buttons (Save_Item).Set_Foreground (White);
      Buttons (Save_Item).Set_Font_Weight (NAT.Styles.Bold);
      Buttons (Delete_Item).Set_Foreground ((153, 44, 44));
      Status.Create (Editor_Card);
      Style_Label (Status, Muted);
   end Build_Editor;

   procedure Build_Page (Kind : Entity_Kind) is
   begin
      Table_Card.Create (Page);
      Table_Card.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Table_Card);
      Table.Kind := Kind;
      Table.Create (Table_Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column ("Bezeichnung", 140);
      case Kind is
         when Property_Page => null;
         when Building_Page =>
            Table.Add_Column ("Liegenschaft", 155);
            Table.Add_Column ("Straße", 180);
            Table.Add_Column ("Postleitzahl", 100);
            Table.Add_Column ("Ort", 145);
         when Unit_Page =>
            Table.Add_Column ("Gebäude", 230);
            Table.Add_Column ("Fläche (m²)", 130);
            Table.Add_Column ("Geschoss", 100);
      end case;
      Build_Editor (Kind);
   end Build_Page;

   procedure Navigate (Kind : Page_Kind) is
   begin
      if Page.Is_Alive then
         if Current_Page = Kind then
            Refresh;
            if Kind /= Overview_Page then Reset_Form (Kind); end if;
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
      Properties.Load;
      Buildings.Load;
      Units.Load;

      if Kind = Overview_Page then
         Build_Overview;
      else
         Build_Page (Kind);
      end if;
      Refresh;
      if Kind /= Overview_Page then Reset_Form (Kind); end if;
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
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_GUI;
