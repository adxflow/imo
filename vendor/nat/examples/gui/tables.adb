with Ada.Strings.Unbounded;
with Ada.Text_IO;
with NAT.GUI.Buttons;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Tables;
with NAT.GUI.Layout;

procedure Tables is
   use Ada.Strings.Unbounded;
   function U (Source : String) return Unbounded_String renames To_Unbounded_String;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;

   type City_Table is new NAT.GUI.Tables.Table_Type with null record;
   overriding procedure On_Select (Item : in out City_Table);
   overriding procedure On_Activate (Item : in out City_Table);
   procedure Display_Cell (Item : City_Table; Event : String) is
      Row : constant Natural := Item.Selected_Row;
   begin
      if Row = 0 then
         Label.Set_Text (Event & ": no selection");
      else
         Label.Set_Text (Event & " row" & Natural'Image (Row) & ": " &
                         Item.Get_Cell (Row, 1) & " / " & Item.Get_Cell (Row, 2));
      end if;
   end Display_Cell;
   overriding procedure On_Select (Item : in out City_Table) is
   begin
      Display_Cell (Item, "Selected");
   end On_Select;
   overriding procedure On_Activate (Item : in out City_Table) is
   begin
      Display_Cell (Item, "Activated");
   end On_Activate;
   Table : City_Table;

   type Read_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Read_Button);
   overriding procedure On_Click (Item : in out Read_Button) is
   begin
      Ada.Text_IO.Put_Line ("Table: rows" & Natural'Image (Table.Row_Count) &
                            ", columns" & Natural'Image (Table.Column_Count));
      for Row in 1 .. Table.Row_Count loop
         for Column in 1 .. Table.Column_Count loop
            Ada.Text_IO.Put_Line ("Row" & Positive'Image (Row) &
                                  " column" & Positive'Image (Column) &
                                  ": [" & Table.Get_Cell (Row, Column) & "]");
         end loop;
      end loop;
      Label.Set_Text ("Cells read; see terminal output");
   end On_Click;
   Read_Cells : Read_Button;
begin
   App.Create;
   Window.Create (App, "NAT - Tables", 640, 360);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);

   Table.Create (Panel);
   Table.Add_Column ("City", 200);
   Table.Add_Column ("Country", 200);
   Table.Add_Row ((U ("Berlin"), U ("Germany")));
   Table.Add_Row ((U ("Paris"), U ("France")));
   Table.Add_Row ((U ("Tokyo"), U ("Japan")));
   Label.Create (Panel, "Select a city");
   Read_Cells.Create (Panel, "Read all cells");
   Window.Show;
   App.Run;
end Tables;
