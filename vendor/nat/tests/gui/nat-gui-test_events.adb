with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Selectors;
with NAT.GUI.Tables;
with NAT.GUI.Menus;
with Ada.Strings.Unbounded;
with NAT.GUI.Backend.Selected;
with Ada.Text_IO;
procedure NAT.GUI.Test_Events is
   package Mock renames NAT.GUI.Backend.Selected;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   type Test_Button is new NAT.GUI.Buttons.Button_Type with record
      Count : Natural := 0;
      Fail : Boolean := False;
      Remove : Boolean := False;
      Remove_Parent : Boolean := False;
      Nested : Boolean := False;
      Nested_Run : Boolean := False;
      Stop_Loop : Boolean := False;
      Event : NAT.GUI.Backend.Event_Id := NAT.GUI.Backend.No_Event;
   end record;
   overriding procedure On_Click (Item : in out Test_Button);
   overriding procedure On_Click (Item : in out Test_Button) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Fail then raise GUI_Error with "Handler failure"; end if;
      if Item.Remove then Item.Destroy; end if;
      if Item.Remove_Parent then Panel.Destroy; end if;
      if Item.Nested then Mock.Click (Item.Event); end if;
      if Item.Nested_Run then App.Run; end if;
      if Item.Stop_Loop then
         App.Stop;
         App.Stop; -- Idempotent while unwinding.
         begin
            App.Destroy;
            raise Program_Error with "Destroyed application before Run returned";
         exception when GUI_Error => null;
         end;
      end if;
   end On_Click;
   Button : Test_Button;
   type Test_Selector is new NAT.GUI.Selectors.Selector_Type with record
      Count : Natural := 0;
      Remove : Boolean := False;
   end record;
   overriding procedure On_Change (Item : in out Test_Selector);
   overriding procedure On_Change (Item : in out Test_Selector) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Remove then Item.Destroy; end if;
   end On_Change;
   Choice : Test_Selector;
   type Test_Table is new NAT.GUI.Tables.Table_Type with record
      Count, Activations, Column_Clicks, Last_Column : Natural := 0;
      Remove : Boolean := False;
   end record;
   overriding procedure On_Select (Item : in out Test_Table);
   overriding procedure On_Activate (Item : in out Test_Table);
   overriding procedure On_Column_Click (Item : in out Test_Table; Column : Positive);
   overriding procedure On_Select (Item : in out Test_Table) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Remove then Item.Destroy; end if;
   end On_Select;
   overriding procedure On_Activate (Item : in out Test_Table) is
   begin
      Item.Activations := Item.Activations + 1;
   end On_Activate;
   overriding procedure On_Column_Click (Item : in out Test_Table; Column : Positive) is
   begin
      Item.Column_Clicks := Item.Column_Clicks + 1;
      Item.Last_Column := Column;
      if Item.Remove then Item.Destroy; end if;
   end On_Column_Click;
   Grid : Test_Table;
   Bar : NAT.GUI.Menus.Menu_Bar_Type;
   File_Menu : NAT.GUI.Menus.Menu_Type;
   type Test_Menu_Item is new NAT.GUI.Menus.Menu_Item_Type with record
      Count : Natural := 0;
      Remove : Boolean := False;
      Remove_Parent : Boolean := False;
   end record;
   overriding procedure On_Activate (Item : in out Test_Menu_Item);
   overriding procedure On_Activate (Item : in out Test_Menu_Item) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Remove then Item.Destroy; end if;
      if Item.Remove_Parent then Bar.Destroy; end if;
   end On_Activate;
   Action : Test_Menu_Item;
   function U (Source : String) return Ada.Strings.Unbounded.Unbounded_String
     renames Ada.Strings.Unbounded.To_Unbounded_String;
   Old_Handle : Mock.Handle_Type;
   Old_Event, New_Event, Old_Activation, First_Header, Second_Header : NAT.GUI.Backend.Event_Id;
   use type NAT.GUI.Backend.Event_Id;
   use type Mock.Handle_Type;
   procedure Check (Condition : Boolean) is
   begin
      if not Condition then raise Program_Error with "Event test failed"; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "Events", 400, 300);
   Panel.Create (Window);
   Button.Create (Panel, "Click");
   Old_Handle := Mock.Last_Handle;
   Old_Event := Mock.Last_Event;
   -- A rejected duplicate Create must not invalidate the original event.
   begin
      Button.Create (Panel, "Duplicate");
      raise Program_Error with "Duplicate Create accepted";
   exception when GUI_Error => null;
   end;
   Mock.Click (Old_Event);
   Check (Button.Count = 1);
   Button.Fail := True;
   begin
      Mock.Click (Old_Event);
      raise Program_Error with "Handler exception lost";
   exception when GUI_Error => null;
   end;
   Button.Fail := False;
   Button.Remove := True;
   Mock.Click (Old_Event);
   Check (Button.Count = 3 and not Button.Is_Alive);
   Mock.Click (Old_Event);
   Check (Button.Count = 3);
   Button.Remove := False;
   Mock.Reuse_Next_Handle (Old_Handle);
   Button.Create (Panel, "Again");
   Check (Mock.Last_Handle = Old_Handle);
   New_Event := Mock.Last_Event;
   Mock.Click (Old_Event);
   Check (Button.Count = 3);
   Mock.Click (New_Event);
   Check (Button.Count = 4);
   Button.Event := New_Event;
   Button.Nested := True;
   begin
      Mock.Click (New_Event);
      raise Program_Error with "Nested event accepted";
   exception when GUI_Error => null;
   end;
   Button.Nested := False;
   Check (Button.Count = 5);
   declare
      task Worker is
         entry Result (Rejected : out Boolean);
      end Worker;
      task body Worker is
         Failed : Boolean := False;
      begin
         begin
            Mock.Click (New_Event);
         exception when GUI_Error => Failed := True;
         end;
         accept Result (Rejected : out Boolean) do
            Rejected := Failed;
         end Result;
      end Worker;
      Rejected : Boolean;
   begin
      Worker.Result (Rejected);
      Check (Rejected);
   end;
   Check (Button.Count = 5);
   Button.Nested_Run := True;
   Mock.Queue_Click (New_Event);
   begin
      App.Run;
      raise Program_Error with "Nested Run accepted";
   exception when GUI_Error => null;
   end;
   Button.Nested_Run := False;
   Check (Button.Count = 6);
   Button.Remove_Parent := True;
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Button.Count = 7 and not Panel.Is_Alive and not Button.Is_Alive);
   Mock.Click (New_Event);
   Check (Button.Count = 7);
   -- Selector callbacks use the same event identities and lifetime rules.
   Panel.Create (Window);
   Choice.Create (Panel);
   Old_Handle := Mock.Last_Handle;
   Old_Event := Mock.Last_Event;
   Choice.Add_Item ("One");
   Choice.Set_Selected (1);
   Check (Choice.Count = 0);
   Mock.Click (Old_Event);
   Check (Choice.Count = 1);
   Choice.Remove := True;
   Mock.Click (Old_Event);
   Check (Choice.Count = 2 and not Choice.Is_Alive);
   Mock.Reuse_Next_Handle (Old_Handle);
   Choice.Create (Panel);
   Check (Mock.Last_Handle = Old_Handle and Choice.Get_Selected = 0);
   New_Event := Mock.Last_Event;
   Choice.Remove := False;
   Mock.Click (Old_Event);
   Check (Choice.Count = 2);
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Choice.Count = 3);
   Panel.Destroy;
   Mock.Click (New_Event);
   Check (Choice.Count = 3 and not Choice.Is_Alive);
   Panel.Create (Window);
   Grid.Create (Panel);
   Grid.Add_Column ("Text", Clickable => True);
   Grid.Add_Column ("Number", Clickable => True);
   Grid.Add_Column ("Non-clickable");
   Old_Handle := Mock.Last_Handle;
   Old_Event := Mock.Last_Event;
   Old_Activation := Mock.Last_Activation;
   First_Header := Mock.Column_Event (Old_Handle, 1);
   Second_Header := Mock.Column_Event (Old_Handle, 2);
   Check (First_Header /= Second_Header and First_Header /= Backend.No_Event and
          Second_Header /= Backend.No_Event and Mock.Column_Event (Old_Handle, 3) = Backend.No_Event);
   Grid.Add_Row ((U ("One"), U ("1"), U ("X")));
   Grid.Select_Row (1);
   Grid.Set_Column_Title (1, "Text updated");
   Check (Mock.Column_Title (Old_Handle, 1) = "Text updated" and Grid.Selected_Row = 1 and
          Mock.Column_Event (Old_Handle, 1) = First_Header and Grid.Column_Clicks = 0);
   begin
      Grid.Add_Column ("Rejected", Clickable => True);
      raise Program_Error with "Nonempty table accepted a column";
   exception when GUI_Error => null;
   end;
   Check (Grid.Column_Count = 3 and Grid.Row_Count = 1);
   Mock.Click (Second_Header);
   Check (Grid.Last_Column = 2 and Grid.Column_Clicks = 1 and Grid.Selected_Row = 1);
   Mock.Click (First_Header);
   Check (Grid.Last_Column = 1 and Grid.Column_Clicks = 2 and Grid.Count = 0);
   Check (Grid.Count = 0);
   Mock.Click (Old_Event);
   Check (Grid.Count = 1);
   Mock.Click (Old_Activation);
   Check (Grid.Activations = 1 and Grid.Count = 1);
   Grid.Remove := True;
   Mock.Click (Old_Event);
   Check (Grid.Count = 2 and not Grid.Is_Alive);
   -- Both captured header events from the old incarnation are stale.
   Mock.Reuse_Next_Handle (Old_Handle);
   Grid.Create (Panel);
   Grid.Add_Column ("Text", Clickable => True);
   Check (Mock.Last_Handle = Old_Handle and Grid.Row_Count = 0);
   New_Event := Mock.Last_Event;
   Grid.Remove := False;
   Mock.Click (First_Header);
   Mock.Click (Second_Header);
   Check (Grid.Column_Clicks = 2);
   Mock.Queue_Click (Mock.Column_Event (Old_Handle, 1));
   App.Run;
   Check (Grid.Column_Clicks = 3 and Grid.Last_Column = 1);
   Mock.Click (Old_Event);
   Check (Grid.Count = 2);
   Mock.Click (Old_Activation);
   Check (Grid.Activations = 1);
   Mock.Click (Mock.Last_Activation);
   Check (Grid.Activations = 2);
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Grid.Count = 3);
   Grid.Remove := True;
   Mock.Click (Mock.Column_Event (Old_Handle, 1));
   Check (Grid.Column_Clicks = 4 and not Grid.Is_Alive);
   Panel.Destroy;
   Mock.Click (New_Event);
   Check (Grid.Count = 3 and not Grid.Is_Alive);
   Bar.Create (Window);
   File_Menu.Create (Bar, "File");
   Action.Create (File_Menu, "Action");
   Old_Handle := Mock.Last_Handle;
   Old_Activation := Mock.Last_Activation;
   Check (Action.Count = 0);
   Mock.Click (Old_Activation);
   Check (Action.Count = 1);
   Action.Remove := True;
   Mock.Click (Old_Activation);
   Check (Action.Count = 2 and not Action.Is_Alive);
   Mock.Reuse_Next_Handle (Old_Handle);
   Action.Create (File_Menu, "Again");
   Check (Mock.Last_Handle = Old_Handle);
   New_Event := Mock.Last_Activation;
   Action.Remove := False;
   Mock.Click (Old_Activation);
   Check (Action.Count = 2);
   Action.Remove_Parent := True;
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Action.Count = 3 and not Action.Is_Alive and not File_Menu.Is_Alive and not Bar.Is_Alive);
   Mock.Click (New_Event);
   Check (Action.Count = 3);
   App.Destroy;
   Mock.Click (New_Event);
   -- Stop from a callback leaves the session and widget tree alive.
   App.Create;
   Window.Create (App, "Stop", 400, 300);
   Panel.Create (Window);
   Button.Create (Panel, "Stop");
   Button.Count := 0;
   Button.Remove_Parent := False;
   Button.Stop_Loop := True;
   New_Event := Mock.Last_Event;
   Window.Show;
   App.Stop;
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Button.Count = 1 and App.Is_Alive and Window.Is_Alive and Button.Is_Alive);
   App.Stop;
   Mock.Queue_Click (New_Event);
   App.Run;
   Check (Button.Count = 2 and Window.Is_Alive and Button.Is_Alive);
   App.Destroy;
   Check (not Button.Is_Alive and Mock.Live_Count = 0);
   Ada.Text_IO.Put_Line ("Event tests passed");
end NAT.GUI.Test_Events;
