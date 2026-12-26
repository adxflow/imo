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
with NAT.Tabs;
with NAT.Dialogs;
with NAT.Styles;
with IMO_NAT_Editors;

procedure IMO_NAT is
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

   type Entity_Kind is (Property_Page, Building_Page, Unit_Page);
   type Action_Kind is (New_Item, Edit_Item, Delete_Item, Reload);

   function Page_Title (Kind : Entity_Kind) return String is
     (case Kind is
         when Property_Page => "Liegenschaften",
         when Building_Page => "Gebäude",
         when Unit_Page     => "Einheiten");

   function Action_Title (Action : Action_Kind) return String is
     (case Action is
         when New_Item    => "Neu",
         when Edit_Item   => "Bearbeiten",
         when Delete_Item => "Löschen",
         when Reload      => "Aktualisieren");

   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Root : NAT.Panels.Panel_Type;
   Heading : NAT.Labels.Label_Type;
   Tabs : NAT.Tabs.Tab_Bar_Type;
   Pages : array (Entity_Kind) of NAT.Tabs.Tab_Type;
   Actions : array (Entity_Kind) of NAT.Panels.Panel_Type;
   Status : array (Entity_Kind) of NAT.Labels.Label_Type;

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
   Tables : array (Entity_Kind) of Entity_Table;

   type Action_Button is new NAT.Buttons.Button_Type with record
      Kind : Entity_Kind := Property_Page;
      Action : Action_Kind := New_Item;
   end record;
   overriding procedure On_Click (Item : in out Action_Button);
   overriding procedure On_Click (Item : in out Action_Button) is
   begin
      Perform (Item.Kind, Item.Action);
   end On_Click;
   Buttons : array (Entity_Kind, Action_Kind) of Action_Button;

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

   procedure Refresh is
   begin
      Properties.Load;
      Buildings.Load;
      Units.Load;

      Tables (Property_Page).Clear;
      for Item of Properties loop
         Tables (Property_Page).Add_Row
           ((Text (Image (Item.Id)), Item.Name));
      end loop;

      Tables (Building_Page).Clear;
      for Item of Buildings loop
         Tables (Building_Page).Add_Row
           ((Text (Image (Item.Id)), Item.Name,
             Text (Property_Name (Item.Property_Id)), Item.Street,
             Item.Postal_Code, Item.City));
      end loop;

      Tables (Unit_Page).Clear;
      for Item of Units loop
         Tables (Unit_Page).Add_Row
           ((Text (Image (Item.Id)), Item.Name,
             Text (Building_Name (Item.Building_Id)),
             Text (Area_Image (Item.Area)), Text (Image (Item.Floor))));
      end loop;

      Status (Property_Page).Set_Text (Image (Properties.Count) & " Liegenschaften");
      Status (Building_Page).Set_Text (Image (Buildings.Count) & " Gebäude");
      Status (Unit_Page).Set_Text (Image (Units.Count) & " Einheiten");
   end Refresh;

   function Selected_Id (Kind : Entity_Kind) return Id_Type is
      Row : constant Natural := Tables (Kind).Selected_Row;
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
               when Property_Page => IMO_NAT_Editors.Edit_Property (Window, Id),
               when Building_Page => IMO_NAT_Editors.Edit_Building (Window, Id),
               when Unit_Page     => IMO_NAT_Editors.Edit_Unit (Window, Id));
      end if;

      if Changed then
         Refresh;
      end if;
   exception
      when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
         D.Message (Window, "Vorgang fehlgeschlagen",
                    Ada.Exceptions.Exception_Message (E), D.Error);
   end Perform;

   procedure Build_Page (Kind : Entity_Kind) is
   begin
      Pages (Kind).Create (Tabs, Page_Title (Kind));
      Pages (Kind).Set_Layout (NAT.Layout.Vertical, Padding => 12, Spacing => 8);

      Actions (Kind).Create (Pages (Kind));
      Actions (Kind).Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      for Action in Action_Kind loop
         Buttons (Kind, Action).Kind := Kind;
         Buttons (Kind, Action).Action := Action;
         Buttons (Kind, Action).Create (Actions (Kind), Action_Title (Action));
      end loop;

      Tables (Kind).Kind := Kind;
      Tables (Kind).Create (Pages (Kind));
      Tables (Kind).Add_Column ("ID", 80);
      Tables (Kind).Add_Column ("Name", 240);
      case Kind is
         when Property_Page =>
            null;
         when Building_Page =>
            Tables (Kind).Add_Column ("Liegenschaft", 200);
            Tables (Kind).Add_Column ("Straße", 190);
            Tables (Kind).Add_Column ("PLZ", 85);
            Tables (Kind).Add_Column ("Ort", 165);
         when Unit_Page =>
            Tables (Kind).Add_Column ("Gebäude", 230);
            Tables (Kind).Add_Column ("Fläche (m²)", 130);
            Tables (Kind).Add_Column ("Geschoss", 100);
      end case;
      Status (Kind).Create (Pages (Kind));
   end Build_Page;

begin
   IMO.Application.Initialize;
   App.Create;
   Window.Create (App, "IMO - Immobilienverwaltung", 1100, 680);
   Root.Create (Window);
   Root.Set_Layout (NAT.Layout.Vertical, Padding => 12, Spacing => 8);
   Heading.Create (Root, "Immobilienverwaltung");
   Heading.Set_Font_Size (20);
   Heading.Set_Font_Weight (NAT.Styles.Bold);
   Heading.Set_Foreground ((36, 54, 75));

   Tabs.Create (Root);
   for Kind in Entity_Kind loop
      Build_Page (Kind);
   end loop;
   Tabs.Set_Selected (1);
   Refresh;

   Window.Show;
   App.Run;
   IMO.Application.Shutdown;
exception
   when others =>
      IMO.Application.Shutdown;
      raise;
end IMO_NAT;
