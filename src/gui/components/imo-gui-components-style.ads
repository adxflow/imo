with NAT.GUI.Styles;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Tables;
with NAT.GUI.Entries;
with NAT.GUI.Selectors;

package IMO.GUI.Components.Style is
   Navy       : constant NAT.GUI.Styles.Color_Type := (34, 52, 72);
   Canvas     : constant NAT.GUI.Styles.Color_Type := (234, 239, 242);
   White      : constant NAT.GUI.Styles.Color_Type := (255, 255, 255);
   Sidebar_BG : constant NAT.GUI.Styles.Color_Type := (247, 249, 250);
   Selected_BG : constant NAT.GUI.Styles.Color_Type := (219, 234, 248);
   Muted      : constant NAT.GUI.Styles.Color_Type := (93, 110, 125);
   Green      : constant NAT.GUI.Styles.Color_Type := (31, 119, 88);

   procedure Style_Card (Item : in out NAT.GUI.Panels.Panel_Type);
   procedure Style_Label (Item : in out NAT.GUI.Labels.Label_Type; Color : NAT.GUI.Styles.Color_Type);
   procedure Style_Table (Item : in out NAT.GUI.Tables.Table_Type'Class);

   procedure Set_Field_Message (Label : in out NAT.GUI.Labels.Label_Type;
                                Caption : String; Message : String := "");

   procedure Create_Table
     (Card, Parent : in out NAT.GUI.Panels.Panel_Type;
      Table : in out NAT.GUI.Tables.Table_Type'Class;
      Caption : String := "Bezeichnung");

   procedure Add_Field
     (Parent, Panel : in out NAT.GUI.Panels.Panel_Type;
      Label : in out NAT.GUI.Labels.Label_Type;
      Input : in out NAT.GUI.Entries.Entry_Type;
      Caption : String);

   procedure Add_Selector
     (Parent, Panel : in out NAT.GUI.Panels.Panel_Type;
      Label : in out NAT.GUI.Labels.Label_Type;
      Input : in out NAT.GUI.Selectors.Selector_Type;
      Caption : String);
end IMO.GUI.Components.Style;
