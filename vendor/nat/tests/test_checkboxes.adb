with Ada.Text_IO;
with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Checkboxes;
procedure Test_Checkboxes is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   type Toggle is new NAT.Checkboxes.Checkbox_Type with record
      Changes : Natural := 0;
   end record;
   overriding procedure On_Change (Item : in out Toggle);
   overriding procedure On_Change (Item : in out Toggle) is
   begin
      Item.Changes := Item.Changes + 1;
   end On_Change;
   A, B : Toggle;
   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "Checkboxes", 400, 200);
   Panel.Create (Window);
   A.Create (Panel, "A");
   B.Create (Panel, "B", Checked => True);
   Check (not A.Is_Checked and B.Is_Checked, "initial state");
   A.Set_Checked (True);
   B.Set_Checked (False);
   Check (A.Is_Checked and not B.Is_Checked, "updated state");
   A.Set_Checked (True);
   Check (A.Changes = 0 and B.Changes = 0, "unexpected event");
   Window.Destroy;
   Check (not A.Is_Alive and not B.Is_Alive, "parent destruction");
   begin
      A.Set_Checked (False);
      raise Program_Error with "Dead checkbox accepted";
   exception
      when NAT.GUI_Error => null;
   end;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Checkbox tests passed");
end Test_Checkboxes;
