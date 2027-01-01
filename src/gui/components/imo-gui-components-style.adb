with NAT.GUI.Layout;

package body IMO.GUI.Components.Style is
   procedure Style_Card (Item : in out NAT.GUI.Panels.Panel_Type) is
   begin
      Item.Set_Background (White);
   end Style_Card;

   procedure Style_Label (Item : in out NAT.GUI.Labels.Label_Type; Color : NAT.GUI.Styles.Color_Type) is
   begin
      Item.Set_Text_Alignment (NAT.GUI.Styles.Left);
      Item.Set_Foreground (Color);
   end Style_Label;

   procedure Style_Table (Item : in out NAT.GUI.Tables.Table_Type'Class) is
   begin
      Item.Set_Background (White);
      Item.Set_Foreground (Navy);
   end Style_Table;

   procedure Set_Field_Message (Label : in out NAT.GUI.Labels.Label_Type;
                                Caption : String; Message : String := "") is
   begin
      Label.Set_Text (if Message = "" then Caption else Caption & " – " & Message);
      Label.Set_Foreground (if Message = "" then Muted else (180, 35, 35));
   end Set_Field_Message;

   procedure Create_Table
     (Card, Parent : in out NAT.GUI.Panels.Panel_Type;
      Table : in out NAT.GUI.Tables.Table_Type'Class;
      Caption : String := "Bezeichnung") is
   begin
      Card.Create (Parent);
      Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Card);
      Table.Create (Card);
      Style_Table (Table);
      Table.Add_Column ("ID", 55);
      Table.Add_Column (Caption, 140);
   end Create_Table;

   procedure Add_Field
     (Parent, Panel : in out NAT.GUI.Panels.Panel_Type;
      Label : in out NAT.GUI.Labels.Label_Type;
      Input : in out NAT.GUI.Entries.Entry_Type;
      Caption : String) is
   begin
      Panel.Create (Parent);
      Panel.Set_Expansion (Horizontal => True, Vertical => False);
      Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Label.Create (Panel, Caption);
      Style_Label (Label, Muted);
      Input.Create (Panel);
      Input.Set_Expansion (Horizontal => True, Vertical => False);
   end Add_Field;

   procedure Add_Selector
     (Parent, Panel : in out NAT.GUI.Panels.Panel_Type;
      Label : in out NAT.GUI.Labels.Label_Type;
      Input : in out NAT.GUI.Selectors.Selector_Type;
      Caption : String) is
   begin
      Panel.Create (Parent);
      Panel.Set_Expansion (Horizontal => True, Vertical => False);
      Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 0, Spacing => 3);
      Label.Create (Panel, Caption);
      Style_Label (Label, Muted);
      Input.Create (Panel);
      Input.Set_Expansion (Horizontal => True, Vertical => False);
   end Add_Selector;
end IMO.GUI.Components.Style;
