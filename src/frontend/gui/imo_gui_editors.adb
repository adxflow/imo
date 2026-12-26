with Ada.Exceptions;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.Buttons;
with NAT.Dialogs;
with NAT.Entries;
with NAT.Labels;
with NAT.Layout;
with NAT.Panels;
with NAT.Selectors;

package body IMO_GUI_Editors is
   use type IMO.Types.Id_Type;
   package D renames NAT.Dialogs;
   package P renames IMO.Properties;
   package B renames IMO.Buildings;
   package U renames IMO.Units;

   use type D.Dialog_Result_Type;

   function Image (Id : IMO.Types.Id_Type) return String is
     (Ada.Strings.Fixed.Trim (IMO.Types.Id_Type'Image (Id), Both));

   procedure Create_Form
     (Window : in out NAT.Windows.Window_Type;
      Dialog : in out D.Dialog_Type;
      Content, Fields : in out NAT.Panels.Panel_Type;
      Title : String; Height : Positive) is
   begin
      Dialog.Create (Window, Title, 540, Height);
      Content.Create (Dialog);
      Content.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 10);
      Fields.Create (Content);
      Fields.Set_Layout (NAT.Layout.Grid, Padding => 0, Spacing => 8, Columns => 2);
   end Create_Form;

   procedure Add_Field
     (Fields : in out NAT.Panels.Panel_Type;
      Label : in out NAT.Labels.Label_Type;
      Entry_Field : in out NAT.Entries.Entry_Type;
      Caption : String; Value : String := "") is
   begin
      Label.Create (Fields, Caption);
      Entry_Field.Create (Fields, Value);
   end Add_Field;

   procedure Add_Actions
     (Dialog : in out D.Dialog_Type;
      Content : in out NAT.Panels.Panel_Type;
      Status : in out NAT.Labels.Label_Type;
      Save_Button : in out NAT.Buttons.Button_Type'Class) is
   begin
      Status.Create (Content);
      Status.Set_Foreground ((185, 28, 28));
      Save_Button.Create (Content, "Speichern");
      Dialog.Add_Button ("Abbrechen", D.Cancelled);
   end Add_Actions;

   procedure Report
     (Status : in out NAT.Labels.Label_Type;
      Error : Ada.Exceptions.Exception_Occurrence) is
   begin
      Status.Set_Text ("Speichern fehlgeschlagen: " &
                       Ada.Exceptions.Exception_Message (Error));
   end Report;

   function Property_Name
     (List : P.Property_List_Type; Id : IMO.Types.Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Property_Name;

   function Building_Name
     (List : B.Building_List_Type; Id : IMO.Types.Id_Type) return String is
   begin
      for Item of List loop
         if Item.Id = Id then
            return To_String (Item.Name) & " (#" & Image (Id) & ")";
         end if;
      end loop;
      return "#" & Image (Id);
   end Building_Name;

   function Parse_Area (Text : String) return U.Area_Type is
      Value : String := Ada.Strings.Fixed.Trim (Text, Both);
   begin
      -- Accept either the German decimal comma or the Ada decimal point.
      -- Grouping separators are not supported.
      for C of Value loop
         if C = ',' then
            C := '.';
         end if;
      end loop;
      return U.Area_Type'Value (Value);
   end Parse_Area;

   function Edit_Property
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean
   is
      Dialog : D.Dialog_Type;
      Content, Fields : NAT.Panels.Panel_Type;
      Name_Label, Status : NAT.Labels.Label_Type;
      Name : NAT.Entries.Entry_Type;

      type Save_Button_Type is new NAT.Buttons.Button_Type with null record;
      overriding procedure On_Click (Item : in out Save_Button_Type);
      overriding procedure On_Click (Item : in out Save_Button_Type) is
         pragma Unreferenced (Item);
         Property : P.Property_Type;
      begin
         if Id = IMO.Types.No_Id then
            Property.Create;
         else
            Property.Open (Id);
         end if;
         Property.Set_Name (Name.Get_Text);
         Property.Save;
         Dialog.End_Modal (D.Accepted);
      exception
         when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
            Report (Status, E);
      end On_Click;

      Save_Button : Save_Button_Type;
      Saved : Boolean;
   begin
      Create_Form (Window, Dialog, Content, Fields,
        (if Id = IMO.Types.No_Id then "Neue Liegenschaft" else "Liegenschaft bearbeiten"), 230);
      Add_Field (Fields, Name_Label, Name, "Name");
      if Id /= IMO.Types.No_Id then
         declare
            Property : P.Property_Type;
         begin
            Property.Open (Id);
            Name.Set_Text (Property.Get_Name);
         end;
      end if;
      Add_Actions (Dialog, Content, Status, Save_Button);
      Saved := Dialog.Show_Modal = D.Accepted;
      Dialog.Destroy;
      return Saved;
   end Edit_Property;

   function Edit_Building
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean
   is
      Parents : P.Property_List_Type;
      Dialog : D.Dialog_Type;
      Content, Fields : NAT.Panels.Panel_Type;
      Parent_Label, Parent_Value, Name_Label, Street_Label,
        Postal_Label, City_Label, Status : NAT.Labels.Label_Type;
      Parent : NAT.Selectors.Selector_Type;
      Name, Street, Postal_Code, City : NAT.Entries.Entry_Type;

      type Save_Button_Type is new NAT.Buttons.Button_Type with null record;
      overriding procedure On_Click (Item : in out Save_Button_Type);
      overriding procedure On_Click (Item : in out Save_Button_Type) is
         pragma Unreferenced (Item);
         Building : B.Building_Type;
      begin
         if Id = IMO.Types.No_Id then
            declare
               Row : constant Natural := Parent.Get_Selected;
               Property : P.Property_Type;
            begin
               if Row = 0 or else Row > Parents.Count then
                  Status.Set_Text ("Bitte eine Liegenschaft auswählen.");
                  return;
               end if;
               Property.Open (Parents.Element (Positive (Row)).Id);
               Building.Create (Property);
            end;
         else
            Building.Open (Id);
         end if;
         Building.Set_Name (Name.Get_Text);
         Building.Set_Street (Street.Get_Text);
         Building.Set_Postal_Code (Postal_Code.Get_Text);
         Building.Set_City (City.Get_Text);
         Building.Save;
         Dialog.End_Modal (D.Accepted);
      exception
         when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
            Report (Status, E);
      end On_Click;

      Save_Button : Save_Button_Type;
      Saved : Boolean;
   begin
      Parents.Load;
      if Id = IMO.Types.No_Id and then Parents.Is_Empty then
         D.Message (Window, "Gebäude", "Bitte zuerst eine Liegenschaft anlegen.", D.Warning);
         return False;
      end if;
      Create_Form (Window, Dialog, Content, Fields,
        (if Id = IMO.Types.No_Id then "Neues Gebäude" else "Gebäude bearbeiten"), 360);
      Parent_Label.Create (Fields, "Liegenschaft");
      if Id = IMO.Types.No_Id then
         Parent.Create (Fields);
         for Property of Parents loop
            Parent.Add_Item (To_String (Property.Name) & " (#" & Image (Property.Id) & ")");
         end loop;
         if Parents.Count = 1 then
            Parent.Set_Selected (1);
         end if;
      else
         declare
            Building : B.Building_Type;
         begin
            Building.Open (Id);
            Parent_Value.Create (Fields, Property_Name (Parents, Building.Get_Property_Id));
         end;
      end if;

      Add_Field (Fields, Name_Label, Name, "Name");
      Add_Field (Fields, Street_Label, Street, "Straße");
      Add_Field (Fields, Postal_Label, Postal_Code, "Postleitzahl");
      Add_Field (Fields, City_Label, City, "Ort");

      if Id /= IMO.Types.No_Id then
         declare
            Building : B.Building_Type;
         begin
            Building.Open (Id);
            Name.Set_Text (Building.Get_Name);
            Street.Set_Text (Building.Get_Street);
            Postal_Code.Set_Text (Building.Get_Postal_Code);
            City.Set_Text (Building.Get_City);
         end;
      end if;

      Add_Actions (Dialog, Content, Status, Save_Button);
      Saved := Dialog.Show_Modal = D.Accepted;
      Dialog.Destroy;
      return Saved;
   end Edit_Building;

   function Edit_Unit
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean
   is
      Parents : B.Building_List_Type;
      Dialog : D.Dialog_Type;
      Content, Fields : NAT.Panels.Panel_Type;
      Parent_Label, Parent_Value, Name_Label, Area_Label,
        Floor_Label, Status : NAT.Labels.Label_Type;
      Parent : NAT.Selectors.Selector_Type;
      Name, Area, Floor : NAT.Entries.Entry_Type;

      type Save_Button_Type is new NAT.Buttons.Button_Type with null record;
      overriding procedure On_Click (Item : in out Save_Button_Type);
      overriding procedure On_Click (Item : in out Save_Button_Type) is
         pragma Unreferenced (Item);
         Unit : U.Unit_Type;
         Area_Value : U.Area_Type;
         Floor_Value : Integer;
      begin
         begin
            Area_Value := Parse_Area (Area.Get_Text);
            Floor_Value := Integer'Value (Floor.Get_Text);
         exception
            when Constraint_Error =>
               Status.Set_Text ("Bitte gültige Fläche und ganzzahliges Geschoss eingeben.");
               return;
         end;

         if Id = IMO.Types.No_Id then
            declare
               Row : constant Natural := Parent.Get_Selected;
               Building : B.Building_Type;
            begin
               if Row = 0 or else Row > Parents.Count then
                  Status.Set_Text ("Bitte ein Gebäude auswählen.");
                  return;
               end if;
               Building.Open (Parents.Element (Positive (Row)).Id);
               Unit.Create (Building);
            end;
         else
            Unit.Open (Id);
         end if;
         Unit.Set_Name (Name.Get_Text);
         Unit.Set_Area (Area_Value);
         Unit.Set_Floor (Floor_Value);
         Unit.Save;
         Dialog.End_Modal (D.Accepted);
      exception
         when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
            Report (Status, E);
      end On_Click;

      Save_Button : Save_Button_Type;
      Saved : Boolean;
   begin
      Parents.Load;
      if Id = IMO.Types.No_Id and then Parents.Is_Empty then
         D.Message (Window, "Einheit", "Bitte zuerst ein Gebäude anlegen.", D.Warning);
         return False;
      end if;
      Create_Form (Window, Dialog, Content, Fields,
        (if Id = IMO.Types.No_Id then "Neue Einheit" else "Einheit bearbeiten"), 320);
      Parent_Label.Create (Fields, "Gebäude");
      if Id = IMO.Types.No_Id then
         Parent.Create (Fields);
         for Building of Parents loop
            Parent.Add_Item (To_String (Building.Name) & " (#" & Image (Building.Id) & ")");
         end loop;
         if Parents.Count = 1 then
            Parent.Set_Selected (1);
         end if;
      else
         declare
            Unit : U.Unit_Type;
         begin
            Unit.Open (Id);
            Parent_Value.Create (Fields, Building_Name (Parents, Unit.Get_Building_Id));
         end;
      end if;

      Add_Field (Fields, Name_Label, Name, "Name");
      Add_Field (Fields, Area_Label, Area, "Fläche (m²)");
      Add_Field (Fields, Floor_Label, Floor, "Geschoss", "0");

      if Id /= IMO.Types.No_Id then
         declare
            Unit : U.Unit_Type;
         begin
            Unit.Open (Id);
            Name.Set_Text (Unit.Get_Name);
            Area.Set_Text (Ada.Strings.Fixed.Trim (U.Area_Type'Image (Unit.Get_Area), Both));
            Floor.Set_Text (Ada.Strings.Fixed.Trim (Integer'Image (Unit.Get_Floor), Both));
         end;
      end if;

      Add_Actions (Dialog, Content, Status, Save_Button);
      Saved := Dialog.Show_Modal = D.Accepted;
      Dialog.Destroy;
      return Saved;
   end Edit_Unit;
end IMO_GUI_Editors;
