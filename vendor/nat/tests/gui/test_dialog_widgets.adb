with Ada.Text_IO;
with Ada.Strings.Unbounded;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Containers;
with NAT.GUI.Panels;
with NAT.GUI.Layout;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Checkboxes;
with NAT.GUI.Selectors;
with NAT.GUI.Tables;
with NAT.GUI.Buttons;
with NAT.GUI.Dialogs;

procedure Test_Dialog_Widgets (Queue_Response : not null access procedure) is
   package D renames NAT.GUI.Dialogs;
   use type D.Dialog_Result_Type;
   function U (Text : String) return Ada.Strings.Unbounded.Unbounded_String
     renames Ada.Strings.Unbounded.To_Unbounded_String;

   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Dialog : D.Dialog_Type;
   Content, Fields : NAT.GUI.Panels.Panel_Type;
   Name_Label, Role_Label : NAT.GUI.Labels.Label_Type;
   Name : NAT.GUI.Entries.Entry_Type;
   Active : NAT.GUI.Checkboxes.Checkbox_Type;
   Role : NAT.GUI.Selectors.Selector_Type;
   Grid : NAT.GUI.Tables.Table_Type;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Check_Values (Edited : Boolean) is
   begin
      Check (Content.Is_Alive and Fields.Is_Alive and Name_Label.Is_Alive
             and Role_Label.Is_Alive and Name.Is_Alive and Active.Is_Alive
             and Role.Is_Alive and Grid.Is_Alive, "Form widgets not alive");
      Check (Name_Label.Get_Text = (if Edited then "Edited name" else "Name")
             and Role_Label.Get_Text = "Role", "Label readback");
      Check (Name.Get_Text = (if Edited then "Bob" else "Alice"), "Entry readback");
      Check (Active.Is_Checked = (not Edited), "Checkbox readback");
      Check (Role.Get_Selected = (if Edited then 1 else 2), "Selector readback");
      Check (Grid.Column_Count = 2 and Grid.Row_Count = 2
             and Grid.Get_Cell (1, 1) = "Berlin"
             and Grid.Get_Cell (2, 1) = (if Edited then "Lyon" else "Paris")
             and Grid.Get_Cell (2, 2) = "France"
             and Grid.Selected_Row = (if Edited then 2 else 1), "Table readback");
   end Check_Values;

   type Response_Button is new NAT.GUI.Buttons.Button_Type with record
      Count : Natural := 0;
      Result : D.Dialog_Result_Type := D.Accepted;
   end record;
   overriding procedure On_Click (Item : in out Response_Button);
   overriding procedure On_Click (Item : in out Response_Button) is
      Edited : constant Boolean := Item.Result = D.Accepted;
   begin
      -- Read the existing values from inside the active modal loop.
      Check_Values (not Edited);
      Item.Count := Item.Count + 1;
      Name_Label.Set_Text (if Edited then "Edited name" else "Name");
      Name.Set_Text (if Edited then "Bob" else "Alice");
      Active.Set_Checked (not Edited);
      Role.Set_Selected (if Edited then 1 else 2);
      Grid.Set_Cell (2, 1, (if Edited then "Lyon" else "Paris"));
      Grid.Select_Row (if Edited then 2 else 1);
      Check_Values (Edited);
      Dialog.End_Modal (Item.Result);
   end On_Click;

   Action : Response_Button;

   procedure Build_Content (Parent : in out NAT.GUI.Containers.Container_Type'Class) is
   begin
      Content.Create (Parent);
      Content.Set_Layout (NAT.GUI.Layout.Vertical);
      Fields.Create (Content);
      Fields.Set_Layout (NAT.GUI.Layout.Grid, Columns => 2);
      Name_Label.Create (Fields, "Name");
      Name.Create (Fields, "Alice");
      Role_Label.Create (Fields, "Role");
      Role.Create (Fields);
      Role.Add_Item ("Administrator");
      Role.Add_Item ("User");
      Role.Set_Selected (2);
      Active.Create (Content, "Active", Checked => True);
      Grid.Create (Content);
      Grid.Add_Column ("City");
      Grid.Add_Column ("Country");
      Grid.Add_Row ((U ("Berlin"), U ("Germany")));
      Grid.Add_Row ((U ("Paris"), U ("France")));
      Grid.Select_Row (1);
      Action.Count := 0;
      Action.Result := D.Accepted;
      Action.Create (Content, "Apply");
   end Build_Content;

   procedure Check_Destroyed is
   begin
      Check (not Content.Is_Alive and not Fields.Is_Alive and not Name_Label.Is_Alive
             and not Role_Label.Is_Alive and not Name.Is_Alive and not Active.Is_Alive
             and not Role.Is_Alive and not Grid.Is_Alive and not Action.Is_Alive,
             "Form children not destroyed");
   end Check_Destroyed;
begin
   App.Create;
   Window.Create (App, "Form owner", 600, 440);

   -- The same container-independent form works in an ordinary window.
   Build_Content (Window);
   Check_Values (False);
   Check (Action.Is_Alive, "Window form button not alive");
   Content.Destroy;
   Check_Destroyed;
   Check (Window.Is_Alive, "Window destroyed with content");

   -- Reuse the same objects and builder inside a modal dialog.
   Dialog.Create (Window, "Custom form", 600, 440);
   Build_Content (Dialog);
   Dialog.Add_Button ("Cancel", D.Cancelled);
   Check_Values (False);
   Window.Show;
   Queue_Response.all;
   Check (Dialog.Show_Modal = D.Accepted, "Form acceptance");
   Check (Dialog.Is_Alive and Action.Is_Alive and Action.Count = 1, "Accepted form lifetime");
   Check_Values (True);

   -- Reopening preserves widget values. Cancel does not implicitly roll back
   -- values; the callback deliberately edits them back to the initial values.
   Action.Result := D.Cancelled;
   Queue_Response.all;
   Check (Dialog.Show_Modal = D.Cancelled, "Form cancellation");
   Check (Dialog.Is_Alive and Action.Count = 2, "Cancelled form lifetime");
   Check_Values (False);

   Dialog.Destroy;
   Check (not Dialog.Is_Alive and Window.Is_Alive, "Dialog destruction");
   Check_Destroyed;

   Dialog.Create (Window, "Recreated form", 600, 440);
   Build_Content (Dialog);
   Check_Values (False);
   Window.Destroy;
   Check (not Dialog.Is_Alive, "Owner did not destroy dialog");
   Check_Destroyed;
   App.Destroy;
   Check (not App.Is_Alive, "Application not destroyed");
   Ada.Text_IO.Put_Line ("Dialog widget integration tests passed");
end Test_Dialog_Widgets;
