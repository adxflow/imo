with Ada.Text_IO;
with Ada.Strings.Unbounded;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Tables;

procedure Test_Table_Cells is
   use Ada.Strings.Unbounded;
   function U (Text : String) return Unbounded_String renames To_Unbounded_String;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   A, B : NAT.GUI.Tables.Table_Type;
   -- UTF-8 bytes for "München", independent of source encoding switches.
   Unicode_Text : constant String :=
     "M" & Character'Val (16#C3#) & Character'Val (16#BC#) & "nchen";
   Long_Text : constant String (1 .. 512) := (others => 'x');

   procedure Check_Cell (Item : NAT.GUI.Tables.Table_Type'Class;
                         Name : String; Row, Column : Positive; Expected : String) is
      Actual : constant String := Item.Get_Cell (Row, Column);
   begin
      if Actual /= Expected then
         Ada.Text_IO.Put_Line (Name & " row" & Positive'Image (Row) &
                               " column" & Positive'Image (Column));
         Ada.Text_IO.Put_Line ("Expected [" & Expected & "] length" &
                               Natural'Image (Expected'Length));
         Ada.Text_IO.Put_Line ("Actual   [" & Actual & "] length" &
                               Natural'Image (Actual'Length));
         raise Program_Error with "Table cell readback mismatch";
      end if;
   end Check_Cell;
begin
   App.Create;
   Window.Create (App, "Table cell readback", 640, 400);
   Panel.Create (Window);
   A.Create (Panel);
   B.Create (Panel);
   A.Add_Column ("City");
   A.Add_Column ("Country");
   B.Add_Column ("Text");
   A.Add_Row ((U ("Berlin"), U ("Germany")));
   A.Add_Row ((U ("Paris"), U ("France")));
   A.Add_Row ((U (Unicode_Text), U ("")));
   B.Add_Row ((1 => U (Long_Text)));

   -- Read all cells repeatedly across independent native table handles.
   for Pass in 1 .. 100 loop
      Check_Cell (A, "A", 1, 1, "Berlin");
      Check_Cell (A, "A", 1, 2, "Germany");
      Check_Cell (A, "A", 2, 1, "Paris");
      Check_Cell (B, "B", 1, 1, Long_Text);
      Check_Cell (A, "A", 2, 2, "France");
      Check_Cell (A, "A", 3, 1, Unicode_Text);
      Check_Cell (A, "A", 3, 2, "");
   end loop;

   A.Set_Cell (2, 1, "Lyon");
   A.Set_Cell (3, 2, "Germany");
   B.Set_Cell (1, 1, "");
   Check_Cell (A, "A", 2, 1, "Lyon");
   Check_Cell (A, "A", 3, 2, "Germany");
   Check_Cell (B, "B", 1, 1, "");
   A.Remove_Row (1);
   Check_Cell (A, "A", 1, 1, "Lyon");
   A.Clear;
   A.Add_Row ((U ("New"), U (Long_Text)));
   Check_Cell (A, "A", 1, 1, "New");
   Check_Cell (A, "A", 1, 2, Long_Text);
   Check_Cell (B, "B", 1, 1, "");

   Window.Destroy;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Table cell readback tests passed");
end Test_Table_Cells;
