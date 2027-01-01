with Ada.Text_IO;
with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Selectors;
procedure Test_Selectors is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;

   type Test_Selector is new NAT.GUI.Selectors.Selector_Type with record
      Changes : Natural := 0;
   end record;
   overriding procedure On_Change (Item : in out Test_Selector);
   overriding procedure On_Change (Item : in out Test_Selector) is
   begin
      Item.Changes := Item.Changes + 1;
   end On_Change;

   A, B : Test_Selector;
   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;
   procedure Reject_Index (Item : in out Test_Selector; Index : Natural) is
      Before : constant Natural := Item.Get_Selected;
   begin
      begin
         Item.Set_Selected (Index);
         raise Program_Error with "Invalid selector index accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      Check (Item.Get_Selected = Before, "Invalid index changed selection");
   end Reject_Index;
begin
   App.Create;
   Window.Create (App, "Selectors", 400, 200);
   Panel.Create (Window);
   A.Create (Panel);
   B.Create (Panel);
   Check (A.Get_Selected = 0 and B.Get_Selected = 0, "initial state");
   Reject_Index (A, 1);
   A.Set_Selected (0);
   A.Add_Item ("Deutschland");
   A.Add_Item ("China");
   A.Add_Item ("Japan");
   B.Add_Item ("Other");
   Check (A.Get_Selected = 0 and B.Get_Selected = 0, "append selected an item");
   A.Set_Selected (3);
   B.Set_Selected (1);
   Check (A.Get_Selected = 3 and B.Get_Selected = 1, "selection independence");
   A.Add_Item ("China");
   Check (A.Get_Selected = 3, "append changed selection");
   A.Set_Selected (4);
   Check (A.Get_Selected = 4, "duplicate item");
   Reject_Index (A, 5);
   Reject_Index (A, Natural'Last);
   Reject_Index (B, 2);
   A.Set_Selected (0);
   Check (A.Get_Selected = 0 and B.Get_Selected = 1, "deselect");
   A.Set_Selected (2);
   A.Clear;
   Check (A.Get_Selected = 0 and B.Get_Selected = 1, "clear");
   A.Clear;
   Reject_Index (A, 1);
   A.Add_Item ("");
   A.Set_Selected (1);
   Check (A.Get_Selected = 1, "empty text item");
   begin
      A.Add_Item ("A" & Character'Val (0) & "B");
      raise Program_Error with "Embedded NUL accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   Reject_Index (A, 2);
   Check (A.Changes = 0 and B.Changes = 0, "unexpected programmatic event");
   A.Destroy;
   A.Create (Panel);
   Check (A.Get_Selected = 0, "recreated selector state");
   Reject_Index (A, 1);
   Window.Destroy;
   Check (not A.Is_Alive and not B.Is_Alive, "parent destruction");
   begin
      A.Add_Item ("Dead");
      raise Program_Error with "Dead selector accepted Add_Item";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   begin
      A.Clear;
      raise Program_Error with "Dead selector accepted Clear";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   begin
      A.Set_Selected (0);
      raise Program_Error with "Dead selector accepted Set_Selected";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   begin
      Check (A.Get_Selected = 0, "dead selector");
      raise Program_Error with "Dead selector accepted Get_Selected";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Selector tests passed");
end Test_Selectors;
