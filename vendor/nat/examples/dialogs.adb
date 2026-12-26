with Ada.Text_IO;
with Ada.Strings.Unbounded;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Layout;
with NAT.Buttons;
with NAT.Labels;
with NAT.Entries;
with NAT.Checkboxes;
with NAT.Selectors;
with NAT.Tables;
with NAT.Dialogs;

procedure Dialogs is
   package D renames NAT.Dialogs;
   use type D.Dialog_Result_Type;
   function U (Text : String) return Ada.Strings.Unbounded.Unbounded_String
     renames Ada.Strings.Unbounded.To_Unbounded_String;
   App : NAT.Application.Application_Type;
   Window : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Status : NAT.Labels.Label_Type;

   procedure Show_Path (Action, Path : String) is
      Text : constant String :=
        Action & ": " & (if Path'Length = 0 then "Cancelled" else Path);
   begin
      Status.Set_Text (Text);
      -- Show the exact result even if the native label is too narrow.
      Ada.Text_IO.Put_Line (Text);
   end Show_Path;

   type Action_Kind is (Message, Confirm, Open_File, Save_File, Directory, Form);
   type Action_Button is new NAT.Buttons.Button_Type with record
      Action : Action_Kind := Message;
   end record;
   overriding procedure On_Click (Item : in out Action_Button);
   overriding procedure On_Click (Item : in out Action_Button) is
   begin
      case Item.Action is
         when Message => D.Message (Window, "Information", "Native NAT message.");
         when Confirm =>
            Status.Set_Text (if D.Confirm (Window, "Confirm", "Continue?")
                             then "Accepted" else "Cancelled");
         when Open_File => Show_Path ("Open", D.Open_File (Window));
         when Save_File => Show_Path ("Save", D.Save_File (Window, Default_Name => "example.txt"));
         when Directory => Show_Path ("Directory", D.Select_Directory (Window));
         when Form =>
            declare
               Dialog : D.Dialog_Type;
               Content, Fields : NAT.Panels.Panel_Type;
               Name_Label, Email_Label, Role_Label, Department_Label : NAT.Labels.Label_Type;
               Name_Field, Email_Field : NAT.Entries.Entry_Type;
               Role : NAT.Selectors.Selector_Type;
               Active : NAT.Checkboxes.Checkbox_Type;
               Departments : NAT.Tables.Table_Type;

               type Reset_Button is new NAT.Buttons.Button_Type with null record;
               overriding procedure On_Click (Item : in out Reset_Button);
               overriding procedure On_Click (Item : in out Reset_Button) is
                  pragma Unreferenced (Item);
               begin
                  Name_Field.Set_Text ("");
                  Email_Field.Set_Text ("");
                  Role.Set_Selected (2);
                  Active.Set_Checked (True);
                  Departments.Select_Row (0);
               end On_Click;
               Reset : Reset_Button;
            begin
               Dialog.Create (Window, "Person", 520, 440);
               Content.Create (Dialog);
               Content.Set_Layout (NAT.Layout.Vertical, Padding => 12, Spacing => 8);
               Fields.Create (Content);
               Fields.Set_Layout (NAT.Layout.Grid, Padding => 0, Spacing => 8, Columns => 2);
               Name_Label.Create (Fields, "Name");
               Name_Field.Create (Fields);
               Email_Label.Create (Fields, "Email");
               Email_Field.Create (Fields);
               Role_Label.Create (Fields, "Role");
               Role.Create (Fields);
               Role.Add_Item ("Administrator");
               Role.Add_Item ("User");
               Role.Set_Selected (2);
               Active.Create (Content, "Active", Checked => True);
               Department_Label.Create (Content, "Department");
               Departments.Create (Content);
               Departments.Add_Column ("Name", 200);
               Departments.Add_Column ("Location", 180);
               Departments.Add_Row ((U ("Development"), U ("Berlin")));
               Departments.Add_Row ((U ("Support"), U ("Hamburg")));
               Departments.Add_Row ((U ("Operations"), U ("Freiburg")));
               Reset.Create (Content, "Reset");
               Dialog.Add_Button ("OK", D.Accepted);
               Dialog.Add_Button ("Cancel", D.Cancelled);
               if Dialog.Show_Modal = D.Accepted then
                  declare
                     Row : constant Natural := Departments.Selected_Row;
                     Role_Name : constant String :=
                       (case Role.Get_Selected is
                           when 1 => "Administrator",
                           when 2 => "User",
                           when others => "None");
                     Text : constant String :=
                       Name_Field.Get_Text & " / " & Email_Field.Get_Text
                       & " / " & Role_Name
                       & " / " & (if Active.Is_Checked then "Active" else "Inactive")
                       & " / " & (if Row = 0 then "No department"
                                  else Departments.Get_Cell (Row, 1));
                  begin
                     Status.Set_Text ("Person: " & Text);
                     Ada.Text_IO.Put_Line ("Person: " & Text);
                  end;
               else
                  Status.Set_Text ("Form cancelled");
               end if;
               Dialog.Destroy;
            end;
      end case;
   end On_Click;

   Message_Button, Confirm_Button, Open_Button, Save_Button, Directory_Button, Form_Button : Action_Button;
begin
   App.Create;
   Window.Create (App, "NAT - Dialogs", 560, 380);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical, Padding => 12, Spacing => 8);
   Message_Button.Create (Panel, "Message");
   Confirm_Button.Action := Confirm;
   Confirm_Button.Create (Panel, "Confirm");
   Open_Button.Action := Open_File;
   Open_Button.Create (Panel, "Open file");
   Save_Button.Action := Save_File;
   Save_Button.Create (Panel, "Save file");
   Directory_Button.Action := Directory;
   Directory_Button.Create (Panel, "Select directory");
   Form_Button.Action := Form;
   Form_Button.Create (Panel, "Person form");
   Status.Create (Panel, "Choose a dialog");
   Window.Show;
   App.Run;
end Dialogs;
