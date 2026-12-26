with Ada.Text_IO;
with NAT;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Entries;
procedure Test_Entries is
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   type Test_Entry is new NAT.Entries.Entry_Type with record
      Changes : Natural := 0;
   end record;
   overriding procedure On_Change (Item : in out Test_Entry);
   overriding procedure On_Change (Item : in out Test_Entry) is
   begin
      Item.Changes := Item.Changes + 1;
   end On_Change;
   Field : Test_Entry;
   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "Entries", 400, 200);
   Panel.Create (Window);
   begin
      Field.Create (Panel, "A" & Character'Val (0) & "B");
      raise Program_Error with "NUL in initial text accepted";
   exception
      when NAT.GUI_Error => null;
   end;
   Check (not Field.Is_Alive, "failed creation must leave object unbound");
   Field.Create (Panel, "Initial & text");
   Check (Field.Get_Text = "Initial & text", "initial text");
   Field.Set_Text ("Updated");
   begin
      Field.Set_Text ("A" & Character'Val (0) & "B");
      raise Program_Error with "NUL in updated text accepted";
   exception
      when NAT.GUI_Error => null;
   end;
   Check (Field.Get_Text = "Updated", "updated text");
   Field.Set_Text ("");
   Check (Field.Get_Text = "", "empty text");
   Check (Field.Changes = 0, "unexpected change event");
   Window.Destroy;
   Check (not Field.Is_Alive, "parent destruction");
   begin
      Field.Set_Text ("Invalid");
      raise Program_Error with "Dead entry accepted";
   exception
      when NAT.GUI_Error => null;
   end;
   App.Destroy;
   Ada.Text_IO.Put_Line ("Entry tests passed");
end Test_Entries;
