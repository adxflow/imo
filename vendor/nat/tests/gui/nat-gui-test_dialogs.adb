with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Entries;
with NAT.GUI.Dialogs;
with NAT.GUI.Backend.Selected;
with Ada.Text_IO;
with Test_Dialog_Widgets;

procedure NAT.GUI.Test_Dialogs is
   package D renames NAT.GUI.Dialogs;
   package Mock renames NAT.GUI.Backend.Selected;
   use type D.Dialog_Result_Type;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel, Content : NAT.GUI.Panels.Panel_Type;
   Dialog : D.Dialog_Type;
   Field : NAT.GUI.Entries.Entry_Type;
   Outer_Event, Inner_Event, Other_Event, Hidden_Event : NAT.GUI.Backend.Event_Id;
   Outer_Count, Inner_Count : Natural := 0;
   Deferred_Order : Natural := 0;
   In_Outer : Boolean := False;
   Fail_Inner : Boolean := False;
   Stop_In_Modal : Boolean := False;

   procedure Check (Condition : Boolean; Text : String) is
   begin
      if not Condition then raise Program_Error with Text; end if;
   end Check;

   type Outer_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Outer_Button);
   overriding procedure On_Click (Item : in out Outer_Button) is
      pragma Unreferenced (Item);
   begin
      Outer_Count := Outer_Count + 1;
      if Stop_In_Modal then
         In_Outer := True;
         Mock.Queue_Modal_Click (Other_Event);
         Mock.Queue_Modal_Click (Inner_Event);
         Mock.Queue_Modal_Click (Inner_Event);
         Check (Dialog.Show_Modal = D.Cancelled, "Stop must cancel the active modal");
         In_Outer := False;
      elsif Outer_Count = 1 then
         In_Outer := True;
         Mock.Set_Dialog_Result (NAT.GUI.Backend.Accepted);
         Mock.Queue_Modal_Click (Outer_Event);
         Mock.Queue_Modal_Click (Other_Event);
         Mock.Queue_Modal_Click (Inner_Event);
         Mock.Queue_Modal_Click (Hidden_Event);
         Check (D.Confirm (Window, "Confirm", "Test"), "Confirmation accepted");
         Check (Outer_Count = 1 and Deferred_Order = 0 and Inner_Count = 0,
                "Unexpected event during standard dialog");
         Mock.Queue_Modal_Click (Other_Event);
         Mock.Queue_Modal_Click (Outer_Event);
         Mock.Queue_Modal_Click (Hidden_Event);
         Mock.Queue_Modal_Click (Inner_Event);
         Check (Dialog.Show_Modal = D.Accepted, "Modal result");
         Check (Outer_Count = 1 and Inner_Count = 1 and Deferred_Order = 0
                and Field.Get_Text = "Edited", "Modal event scope and input");
         In_Outer := False;
      else
         Check (not In_Outer, "Reentrant outer callback");
         Deferred_Order := Deferred_Order * 10 + 1;
      end if;
   end On_Click;
   External_Button : Outer_Button;

   type Other_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Other_Button);
   overriding procedure On_Click (Item : in out Other_Button) is
      pragma Unreferenced (Item);
   begin
      Check (not In_Outer, "Reentrant deferred callback");
      Deferred_Order := Deferred_Order * 10 + 2;
      if Deferred_Order = 12 then
         -- A callback drained from the FIFO can open another modal.
         Mock.Queue_Modal_Click (Other_Event);
         D.Message (Window, "Another modal", "Append to deferred FIFO");
         Check (Deferred_Order = 12, "Reentrant callback during FIFO drain");
      end if;
   end On_Click;
   Other_External_Button : Other_Button;

   type Hidden_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Hidden_Button);
   overriding procedure On_Click (Item : in out Hidden_Button) is
      pragma Unreferenced (Item);
   begin
      raise Program_Error with "Inactive dialog event delivered";
   end On_Click;
   Hidden_Dialog : D.Dialog_Type;
   Hidden_Panel : NAT.GUI.Panels.Panel_Type;
   Hidden_Control : Hidden_Button;

   type Inner_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Inner_Button);
   overriding procedure On_Click (Item : in out Inner_Button) is
      pragma Unreferenced (Item);
   begin
      if Fail_Inner then raise GUI_Error with "Modal handler failed"; end if;
      Inner_Count := Inner_Count + 1;
      Check (In_Outer, "Modal child event outside modal");
      if Stop_In_Modal then
         App.Stop;
         return;
      end if;
      begin
         Window.Destroy;
         raise Program_Error with "Destroyed active modal owner";
      exception when GUI_Error => null;
      end;
      begin
         App.Run;
         raise Program_Error with "Nested application Run accepted";
      exception when GUI_Error => null;
      end;
      begin
         Check (D.Confirm (Window, "Nested", "No") = False, "Unexpected nested result");
         raise Program_Error with "Nested modal accepted";
      exception when GUI_Error => null;
      end;
      Field.Set_Text ("Edited");
      Dialog.End_Modal (D.Accepted);
      begin
         Dialog.End_Modal (D.Cancelled);
         raise Program_Error with "Second End_Modal accepted";
      exception when GUI_Error => null;
      end;
      begin
         Mock.Click (Inner_Event);
         raise Program_Error with "Reentrant closing-modal event accepted";
      exception when GUI_Error => null;
      end;
   end On_Click;
   Internal_Button : Inner_Button;

   procedure Queue_Form_Response is
   begin
      Mock.Queue_Modal_Click (Mock.Last_Event);
   end Queue_Form_Response;
begin
   App.Create;
   Window.Create (App, "Dialogs", 500, 300);
   Panel.Create (Window);
   External_Button.Create (Panel, "Outer");
   Outer_Event := Mock.Last_Event;
   Other_External_Button.Create (Panel, "Other");
   Other_Event := Mock.Last_Event;
   Hidden_Dialog.Create (Window, "Inactive form", 300, 180);
   Hidden_Panel.Create (Hidden_Dialog);
   Hidden_Control.Create (Hidden_Panel, "Hidden");
   Hidden_Event := Mock.Last_Event;
   Dialog.Create (Window, "Form", 300, 180);
   Content.Create (Dialog);
   Field.Create (Content, "Original");
   Internal_Button.Create (Content, "Accept");
   Inner_Event := Mock.Last_Event;
   Dialog.Add_Button ("Cancel", D.Cancelled);
   Check (not D.Confirm (Window, "Default", "Cancel"), "Mock default positive");
   Mock.Set_Dialog_Result (NAT.GUI.Backend.Accepted);
   D.Message (Window, "Info", "100% literal text");
   Check (not D.Confirm (Window, "After message", "Cancel"), "Message consumed its fixture");
   Mock.Set_Dialog_Path ("/tmp/example.txt");
   Check (D.Open_File (Window) = "/tmp/example.txt", "Open file result");
   Check (D.Open_File (Window) = "", "Open file cancel");
   Mock.Set_Dialog_Path ("/tmp/save.txt");
   Check (D.Save_File (Window, Default_Name => "save.txt") = "/tmp/save.txt", "Save file result");
   Check (D.Save_File (Window) = "", "Save file cancel");
   Mock.Set_Dialog_Path ("/tmp");
   Check (D.Select_Directory (Window) = "/tmp", "Directory result");
   Check (D.Select_Directory (Window) = "", "Directory cancel");
   Mock.Click (Inner_Event);
   Check (Inner_Count = 0, "Closed dialog child event");
   Mock.Click (Outer_Event);
   Check (Outer_Count = 3 and Inner_Count = 1, "Deferred events lost");
   Check (Deferred_Order = 12212, "Deferred FIFO order or append during drain");
   Mock.Click (Hidden_Event);
   Fail_Inner := True;
   Mock.Queue_Modal_Click (Inner_Event);
   begin
      Check (Dialog.Show_Modal = D.Cancelled, "Modal exception result");
      raise Program_Error with "Modal handler exception lost";
   exception when GUI_Error => null;
   end;
   Fail_Inner := False;
   Check (Dialog.Show_Modal = D.Cancelled, "Default modal cancel / recovered after exception");
   Mock.Set_Dialog_Result (NAT.GUI.Backend.Accepted);
   Check (Dialog.Show_Modal = D.Accepted, "Mock accepted result");
   Stop_In_Modal := True;
   Mock.Queue_Click (Outer_Event);
   App.Run;
   Check (App.Is_Alive and Window.Is_Alive and Dialog.Is_Alive and Field.Is_Alive,
          "Stop destroyed modal objects");
   Check (Inner_Count = 2 and Deferred_Order = 12212,
          "Pending modal or deferred events survived Stop");
   Stop_In_Modal := False;
   Mock.Set_Dialog_Result (NAT.GUI.Backend.Accepted);
   Check (Dialog.Show_Modal = D.Accepted, "Modal did not reopen after Stop");
   Dialog.Destroy;
   Mock.Click (Inner_Event);
   Check (Inner_Count = 2, "Stale dialog event");
   App.Destroy;
   Check (Mock.Live_Count = 0, "Dialog resource leak");
   Ada.Text_IO.Put_Line ("Mock modal dialog tests passed");
   Test_Dialog_Widgets (Queue_Form_Response'Access);
   Check (Mock.Live_Count = 0, "Dialog widget resource leak");
end NAT.GUI.Test_Dialogs;
