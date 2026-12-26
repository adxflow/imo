with NAT.Styles;
with NAT.Panels;
with NAT.Labels;
with NAT.Tables;
with NAT.Buttons;
with NAT.Entries;
with NAT.Selectors;

package GUI.Style is
   Navy       : constant NAT.Styles.Color_Type := (34, 52, 72);
   Canvas     : constant NAT.Styles.Color_Type := (234, 239, 242);
   White      : constant NAT.Styles.Color_Type := (255, 255, 255);
   Sidebar_BG : constant NAT.Styles.Color_Type := (247, 249, 250);
   Selected_BG : constant NAT.Styles.Color_Type := (219, 234, 248);
   Muted      : constant NAT.Styles.Color_Type := (93, 110, 125);
   Green      : constant NAT.Styles.Color_Type := (31, 119, 88);

   Card_Style : constant String :=
     "border: 1px solid #d5d9dc; border-radius: 6px;";
   Nav_Style : constant String :=
     "border: none; box-shadow: none; background-image: none; border-radius: 3px;"
     & " padding: 6px 12px; min-height: 20px;";


   procedure Style_Card (Item : in out NAT.Panels.Panel_Type);
   procedure Style_Label (Item : in out NAT.Labels.Label_Type; Color : NAT.Styles.Color_Type);
   procedure Style_Table (Item : in out NAT.Tables.Table_Type'Class);

   -- Shared visual layout only; each page owns its data and event handlers.
   type Editor_Layout_Type is limited record
      Card, Top, Spacer, Fields, Actions : NAT.Panels.Panel_Type;
      Heading, Status : NAT.Labels.Label_Type;
   end record;

   procedure Create_Editor
     (Item : in out Editor_Layout_Type;
      Parent : in out NAT.Panels.Panel_Type;
      Title : String;
      New_Button, Save_Button, Delete_Button : in out NAT.Buttons.Button_Type'Class);

   procedure Create_Table
     (Card, Parent : in out NAT.Panels.Panel_Type;
      Table : in out NAT.Tables.Table_Type'Class;
      Caption : String := "Bezeichnung");

   procedure Add_Field
     (Parent, Panel : in out NAT.Panels.Panel_Type;
      Label : in out NAT.Labels.Label_Type;
      Input : in out NAT.Entries.Entry_Type;
      Caption : String);

   procedure Add_Selector
     (Parent, Panel : in out NAT.Panels.Panel_Type;
      Label : in out NAT.Labels.Label_Type;
      Input : in out NAT.Selectors.Selector_Type;
      Caption : String);
end GUI.Style;
