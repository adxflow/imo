with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Selectors;
with NAT.GUI.Tables;
with NAT.GUI.Menus;
with NAT.GUI.Dialogs;
with NAT.GUI.Entries;
with Ada.Strings.Unbounded;
with Interfaces.C;
with Ada.Text_IO;
with Test_Dialog_Widgets;
procedure Test_Native_Queue is
   use type Interfaces.C.int;
   function Queue_Clicks (Count : Interfaces.C.int) return Interfaces.C.int
     with Import, Convention => C, External_Name => "nat_test_queue";
   function Queue_Activation (Count : Interfaces.C.int) return Interfaces.C.int
     with Import, Convention => C, External_Name => "nat_test_queue_activation";
   function Queue_Button (Count : Interfaces.C.int) return Interfaces.C.int
     with Import, Convention => C, External_Name => "nat_test_queue_button";
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   type Test_Button is new NAT.GUI.Buttons.Button_Type with record
      Count : Natural := 0;
      Target : Positive := 1;
      Stop_Loop : Boolean := False;
   end record;
   overriding procedure On_Click (Item : in out Test_Button);
   overriding procedure On_Click (Item : in out Test_Button) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Count = Item.Target then
         if Item.Stop_Loop then
            App.Stop;
            App.Stop;
         else
            Window.Destroy;
         end if;
      end if;
   end On_Click;
   Button : Test_Button;
   type Test_Selector is new NAT.GUI.Selectors.Selector_Type with record
      Count : Natural := 0;
   end record;
   overriding procedure On_Change (Item : in out Test_Selector);
   overriding procedure On_Change (Item : in out Test_Selector) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Count = 1 then
         if Item.Get_Selected /= 1 then raise Program_Error with "Selector state"; end if;
         Item.Set_Selected (0);
         Item.Clear;
         Item.Add_Item ("New");
         Item.Set_Selected (1);
      elsif Item.Count = 2 then
         Window.Destroy;
      end if;
   end On_Change;
   Choice : Test_Selector;
   function U (Source : String) return Ada.Strings.Unbounded.Unbounded_String
     renames Ada.Strings.Unbounded.To_Unbounded_String;
   type Test_Table is new NAT.GUI.Tables.Table_Type with record
      Count, Activations : Natural := 0;
   end record;
   overriding procedure On_Select (Item : in out Test_Table);
   overriding procedure On_Activate (Item : in out Test_Table);
   overriding procedure On_Select (Item : in out Test_Table) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Count = 1 then
         if Item.Selected_Row /= 1 then raise Program_Error with "Table state"; end if;
         Item.Select_Row (0);
         Item.Clear;
         Item.Add_Row ((1 => U ("New")));
         Item.Select_Row (1);
      elsif Item.Count = 2 then
         if Item.Selected_Row /= 1 then raise Program_Error with "Table updated state"; end if;
         Window.Destroy;
      end if;
   end On_Select;
   overriding procedure On_Activate (Item : in out Test_Table) is
   begin
      if Item.Selected_Row /= 1 or else Item.Get_Cell (1, 1) /= "New" then
         raise Program_Error with "Table activation state";
      end if;
      Item.Activations := Item.Activations + 1;
   end On_Activate;
   Grid : Test_Table;
   Bar : NAT.GUI.Menus.Menu_Bar_Type;
   File_Menu : NAT.GUI.Menus.Menu_Type;
   type Test_Menu_Item is new NAT.GUI.Menus.Menu_Item_Type with record
      Count : Natural := 0;
   end record;
   overriding procedure On_Activate (Item : in out Test_Menu_Item);
   overriding procedure On_Activate (Item : in out Test_Menu_Item) is
   begin
      Item.Count := Item.Count + 1;
      if Item.Count = 2 then Window.Destroy; end if;
   end On_Activate;
   Action : Test_Menu_Item;
   use type NAT.GUI.Dialogs.Dialog_Result_Type;
   Dialog : NAT.GUI.Dialogs.Dialog_Type;
   Dialog_Panel : NAT.GUI.Panels.Panel_Type;
   Field : NAT.GUI.Entries.Entry_Type;
   type Modal_Button is new NAT.GUI.Buttons.Button_Type with record
      Count : Natural := 0;
      Result : NAT.GUI.Dialogs.Dialog_Result_Type := NAT.GUI.Dialogs.Accepted;
   end record;
   overriding procedure On_Click (Item : in out Modal_Button);
   overriding procedure On_Click (Item : in out Modal_Button) is
   begin
      Item.Count := Item.Count + 1;
      Field.Set_Text ("Edited");
      Dialog.End_Modal (Item.Result);
   end On_Click;
   Modal_Action : Modal_Button;
   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;
   procedure Queue_Form_Response is
   begin
      Check (Queue_Button (1) /= 0, "Form button injection failed");
   end Queue_Form_Response;
begin
   for Session in 1 .. 5 loop
      App.Create;
      -- A frame without content is valid; showing it must not fit to
      -- a zero-sized native content area.
      Window.Create (App, "Empty window", 320, 200);
      Window.Show;
      Window.Destroy;
      Window.Create (App, "Queue", 320, 200);
      Panel.Create (Window);
      Button.Create (Panel, "Queue");
      Button.Count := 0;
      Button.Target := 20;
      Window.Show;
      Check (Queue_Clicks (20) /= 0, "Queue injection failed");
      App.Run;
      Check (Button.Count = 20, "Lost queued events");
      Check (not Window.Is_Alive, "Window not destroyed");
      Window.Create (App, "Stop and restart", 320, 200);
      Panel.Create (Window);
      Button.Create (Panel, "Stop");
      Button.Count := 0;
      Button.Target := 1;
      Button.Stop_Loop := True;
      Window.Show;
      App.Stop;
      Check (Queue_Clicks (4) /= 0, "Stop injection failed");
      App.Run;
      Check (Button.Count = 1 and App.Is_Alive and Window.Is_Alive and Button.Is_Alive,
             "Stop did not preserve the widget tree or discarded callbacks incorrectly");
      -- Do not show the window again: Run must reuse the visible window.
      App.Stop;
      Button.Target := 3;
      Check (Queue_Clicks (2) /= 0, "Restart injection failed");
      App.Run;
      Check (Button.Count = 3 and Window.Is_Alive, "Restart failed");
      Button.Stop_Loop := False;
      Window.Destroy;
      Window.Create (App, "Stale", 320, 200);
      Panel.Create (Window);
      Button.Create (Panel, "Old");
      Check (Queue_Clicks (5) /= 0, "Stale injection failed");
      Button.Destroy;
      Button.Create (Panel, "New");
      Button.Count := 0;
      Button.Target := 1;
      Window.Show;
      Check (Queue_Clicks (1) /= 0, "New injection failed");
      App.Run;
      Check (Button.Count = 1, "Stale event delivered");
      Window.Create (App, "Selector queue", 320, 200);
      Panel.Create (Window);
      Choice.Create (Panel);
      Choice.Add_Item ("Old");
      Check (Queue_Clicks (5) /= 0, "Stale selector injection failed");
      Choice.Destroy;
      Choice.Create (Panel);
      Choice.Count := 0;
      Choice.Add_Item ("One");
      Choice.Set_Selected (1);
      Window.Show;
      Check (Queue_Clicks (2) /= 0, "Selector injection failed");
      App.Run;
      Check (Choice.Count = 2 and not Choice.Is_Alive, "Selector dispatch failed");
      Window.Create (App, "Table queue", 400, 240);
      Panel.Create (Window);
      Grid.Create (Panel);
      Grid.Add_Column ("Text");
      Grid.Add_Row ((1 => U ("Old")));
      Check (Queue_Clicks (5) /= 0, "Stale table injection failed");
      Check (Queue_Activation (1) /= 0, "Stale activation injection failed");
      Grid.Destroy;
      Grid.Create (Panel);
      Grid.Add_Column ("Text");
      Grid.Count := 0;
      Grid.Activations := 0;
      Grid.Add_Row ((1 => U ("One")));
      Grid.Select_Row (1);
      Window.Show;
      Check (Queue_Clicks (1) /= 0, "Table injection failed");
      Check (Queue_Activation (1) /= 0, "Activation injection failed");
      Check (Queue_Clicks (1) /= 0, "Table injection failed");
      App.Run;
      Check (Grid.Count = 2 and Grid.Activations = 1 and not Grid.Is_Alive, "Table dispatch failed");
      Window.Create (App, "Menu queue", 400, 240);
      Bar.Create (Window);
      File_Menu.Create (Bar, "File");
      Action.Create (File_Menu, "Old");
      Check (Queue_Activation (5) /= 0, "Stale menu injection failed");
      Bar.Destroy;
      Bar.Create (Window);
      File_Menu.Create (Bar, "File");
      Action.Create (File_Menu, "New");
      Action.Count := 0;
      Window.Show;
      Check (Queue_Activation (2) /= 0, "Menu injection failed");
      App.Run;
      Check (Action.Count = 2 and not Action.Is_Alive and not Bar.Is_Alive, "Menu dispatch failed");
      Window.Create (App, "Dialog owner", 400, 240);
      Dialog.Create (Window, "Form", 320, 200);
      Dialog_Panel.Create (Dialog);
      Field.Create (Dialog_Panel, "Original");
      Modal_Action.Create (Dialog_Panel, "Accept");
      Dialog.Add_Button ("Cancel", NAT.GUI.Dialogs.Cancelled);
      Modal_Action.Count := 0;
      Modal_Action.Result := NAT.GUI.Dialogs.Accepted;
      Window.Show;
      Check (Queue_Clicks (2) /= 0, "Modal injection failed");
      Check (Dialog.Show_Modal = NAT.GUI.Dialogs.Accepted, "Modal result");
      Check (Field.Get_Text = "Edited" and Modal_Action.Count = 1, "Modal callback or field");
      Field.Set_Text ("Original");
      Check (Queue_Clicks (1) /= 0, "Second modal injection failed");
      Check (Dialog.Show_Modal = NAT.GUI.Dialogs.Accepted, "Second modal result");
      Check (Field.Get_Text = "Edited" and Modal_Action.Count = 2, "Stale modal click delivered");
      Modal_Action.Result := NAT.GUI.Dialogs.Cancelled;
      Check (Queue_Clicks (1) /= 0, "Cancel modal injection failed");
      Check (Dialog.Show_Modal = NAT.GUI.Dialogs.Cancelled and Modal_Action.Count = 3, "Cancel modal result");
      Dialog.Destroy;
      Window.Destroy;
      App.Destroy;
   end loop;
   Ada.Text_IO.Put_Line ("Native deferred queue tests passed");
   Test_Dialog_Widgets (Queue_Form_Response'Access);
end Test_Native_Queue;
