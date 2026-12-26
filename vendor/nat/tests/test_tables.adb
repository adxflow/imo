with Ada.Text_IO;
with Ada.Strings.Unbounded;
with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Tables;

procedure Test_Tables is
   use Ada.Strings.Unbounded;
   function U (Source : String) return Unbounded_String renames To_Unbounded_String;
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   type Test_Table is new NAT.Tables.Table_Type with record
      Changes, Activations : Natural := 0;
   end record;
   overriding procedure On_Select (Item : in out Test_Table);
   overriding procedure On_Activate (Item : in out Test_Table);
   overriding procedure On_Select (Item : in out Test_Table) is
   begin
      Item.Changes := Item.Changes + 1;
   end On_Select;
   overriding procedure On_Activate (Item : in out Test_Table) is
   begin
      Item.Activations := Item.Activations + 1;
   end On_Activate;
   A, B : Test_Table;

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;
   procedure Reject_Row (Item : in out Test_Table; Cells : NAT.Tables.Cell_Array) is
      Before : constant Natural := Item.Row_Count;
      Selected : constant Natural := Item.Selected_Row;
   begin
      begin
         Item.Add_Row (Cells);
         raise Program_Error with "Invalid row accepted";
      exception
         when NAT.GUI_Error => null;
      end;
      Check (Item.Row_Count = Before and Item.Selected_Row = Selected,
             "Rejected append changed the table");
   end Reject_Row;
begin
   App.Create;
   Window.Create (App, "Tables", 640, 400);
   Panel.Create (Window);
   A.Create (Panel);
   B.Create (Panel);
   Check (A.Column_Count = 0 and A.Row_Count = 0 and A.Selected_Row = 0, "initial state");
   A.Clear;
   A.Select_Row (0);
   Reject_Row (A, (1 => U ("No columns")));
   A.Add_Column ("City", 150);
   A.Add_Column ("Country");
   B.Add_Column ("Text");
   A.Set_Column_Width (1, 80);
   A.Add_Row ((U ("Berlin"), U ("Germany")));
   A.Add_Row ((U ("Paris"), U ("France")));
   B.Add_Row ((1 => U ("Other")));
   Check (A.Column_Count = 2 and B.Column_Count = 1, "column independence");
   Check (A.Row_Count = 2 and B.Row_Count = 1, "table independence");
   Check (A.Selected_Row = 0 and B.Selected_Row = 0, "append selected a row");
   Check (A.Get_Cell (2, 1) = "Paris" and B.Get_Cell (1, 1) = "Other", "cell values");
   A.Select_Row (2);
   A.Set_Background ((255, 255, 255));
   A.Set_Foreground ((34, 52, 72));
   A.Set_Native_Style
     ("* { background-image: none; } "
      & "*:selected { background-color: #b9d7ee; color: #223448; }");
   Check (A.Selected_Row = 2, "styling preserved selection");
   B.Select_Row (1);
   A.Add_Row ((5 => U ("Tokyo"), 6 => U ("")));
   Check (A.Selected_Row = 2 and A.Get_Cell (3, 2) = "", "append preserved selection");
   A.Set_Cell (2, 1, "Lyon");
   A.Set_Cell (3, 2, "Japan");
   Check (A.Get_Cell (2, 1) = "Lyon" and A.Get_Cell (3, 2) = "Japan", "set cell");
   Check (A.Selected_Row = 2, "edit preserved selection");
   Reject_Row (A, (1 => U ("wrong length")));
   Reject_Row (A, (U ("bad" & Character'Val (0)), U ("")));
   begin
      A.Select_Row (4);
      raise Program_Error with "Invalid selection accepted";
   exception when NAT.GUI_Error => null;
   end;
   Check (A.Selected_Row = 2, "invalid selection changed state");
   begin
      A.Add_Column ("Too late");
      raise Program_Error with "Column added to nonempty table";
   exception when NAT.GUI_Error => null;
   end;
   begin
      A.Set_Column_Width (3, 70);
      raise Program_Error with "Unknown column accepted";
   exception when NAT.GUI_Error => null;
   end;
   begin
      A.Set_Cell (2, 1, "A" & Character'Val (0));
      raise Program_Error with "Embedded NUL accepted";
   exception when NAT.GUI_Error => null;
   end;
   begin
      Check (A.Get_Cell (1, 3) = "", "invalid column");
      raise Program_Error with "Invalid cell accepted";
   exception when NAT.GUI_Error => null;
   end;
   begin
      A.Remove_Row (4);
      raise Program_Error with "Invalid removal accepted";
   exception when NAT.GUI_Error => null;
   end;
   A.Remove_Row (1);
   Check (A.Row_Count = 2 and A.Selected_Row = 1 and A.Get_Cell (1, 1) = "Lyon", "remove before selection");
   A.Remove_Row (1);
   Check (A.Row_Count = 1 and A.Selected_Row = 0 and A.Get_Cell (1, 1) = "Tokyo", "remove selected row");
   A.Select_Row (1);
   A.Select_Row (0);
   Check (A.Selected_Row = 0, "deselect");
   A.Select_Row (1);
   A.Clear;
   A.Clear;
   Check (A.Row_Count = 0 and A.Selected_Row = 0 and A.Column_Count = 2 and B.Selected_Row = 1, "clear");
   begin
      A.Add_Column ("Bad" & Character'Val (0));
      raise Program_Error with "Embedded NUL in title accepted";
   exception when NAT.GUI_Error => null;
   end;
   A.Add_Column ("Notes");
   A.Add_Row ((U ("New"), U (""), U ("Third")));
   Check (A.Column_Count = 3 and A.Get_Cell (1, 3) = "Third", "expanded empty table");
   Check (A.Changes = 0 and B.Changes = 0 and A.Activations = 0 and B.Activations = 0, "unexpected programmatic event");
   A.Destroy;
   A.Create (Window);
   Check (A.Row_Count = 0 and A.Selected_Row = 0 and A.Column_Count = 0, "recreated table state");
   A.Add_Column ("Text");
   A.Add_Row ((1 => U ("Fresh")));
   Check (A.Get_Cell (1, 1) = "Fresh", "recreated table content");
   Window.Destroy;
   Check (not A.Is_Alive and not B.Is_Alive, "parent destruction");
   begin
      A.Clear;
      raise Program_Error with "Dead table accepted Clear";
   exception when NAT.GUI_Error => null;
   end;
   begin
      A.Add_Row ((1 => U ("Dead")));
      raise Program_Error with "Dead table accepted Add_Row";
   exception when NAT.GUI_Error => null;
   end;
   begin
      Check (A.Row_Count = 0, "dead table");
      raise Program_Error with "Dead table accepted Row_Count";
   exception when NAT.GUI_Error => null;
   end;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Table tests passed");
end Test_Tables;
