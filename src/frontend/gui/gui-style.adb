with NAT.Layout;

package body GUI.Style is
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

   procedure Create_Editor
     (Item : in out Editor_Layout_Type;
      Parent : in out NAT.Panels.Panel_Type;
      Title : String;
      New_Button, Save_Button, Delete_Button : in out NAT.Buttons.Button_Type'Class) is
   begin
      Item.Card.Create (Parent, Expand => False);
      Item.Card.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Item.Card);
      Item.Top.Create (Item.Card, Expand => False);
      Item.Top.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      Item.Heading.Create (Item.Top, Title);
      Style_Label (Item.Heading, Navy);
      Item.Heading.Set_Font_Weight (NAT.Styles.Bold);
      Item.Spacer.Create (Item.Top);
      New_Button.Create (Item.Top, "+ Neu");

      Item.Fields.Create (Item.Card, Expand => False);
      Item.Fields.Set_Layout (NAT.Layout.Grid, Padding => 0, Spacing => 10, Columns => 2);

      Item.Actions.Create (Item.Card, Expand => False);
      Item.Actions.Set_Layout (NAT.Layout.Horizontal, Padding => 0, Spacing => 8);
      Save_Button.Create (Item.Actions, "Speichern");
      Delete_Button.Create (Item.Actions, "Löschen");
      Save_Button.Set_Background ((41, 90, 130));
      Save_Button.Set_Foreground (White);
      Save_Button.Set_Font_Weight (NAT.Styles.Bold);
      Delete_Button.Set_Foreground ((153, 44, 44));
      Item.Status.Create (Item.Card);
      Style_Label (Item.Status, Muted);
   end Create_Editor;

   procedure Create_Table
     (Card, Parent : in out NAT.Panels.Panel_Type;
      Table : in out NAT.Tables.Table_Type'Class;
      Caption : String := "Bezeichnung") is
   begin
      Card.Create (Parent);
      Card.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Card);
      Table.Create (Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column (Caption, 140);
   end Create_Table;

   procedure Add_Field
     (Parent, Panel : in out NAT.Panels.Panel_Type;
      Label : in out NAT.Labels.Label_Type;
      Input : in out NAT.Entries.Entry_Type;
      Caption : String) is
   begin
      Panel.Create (Parent);
      Panel.Set_Layout (NAT.Layout.Vertical, Padding => 0, Spacing => 3);
      Label.Create (Panel, Caption);
      Style_Label (Label, Muted);
      Input.Create (Panel);
   end Add_Field;

   procedure Add_Selector
     (Parent, Panel : in out NAT.Panels.Panel_Type;
      Label : in out NAT.Labels.Label_Type;
      Input : in out NAT.Selectors.Selector_Type;
      Caption : String) is
   begin
      Panel.Create (Parent);
      Panel.Set_Layout (NAT.Layout.Vertical, Padding => 0, Spacing => 3);
      Label.Create (Panel, Caption);
      Style_Label (Label, Muted);
      Input.Create (Panel);
   end Add_Selector;
end GUI.Style;
