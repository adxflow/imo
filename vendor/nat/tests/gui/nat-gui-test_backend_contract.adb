with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with NAT.GUI.Backend.Selected;
with Test_PNG_Data;

package body NAT.GUI.Test_Backend_Contract is
   use NAT.GUI.Backend;
   use type Ada.Exceptions.Exception_Id;

   procedure Emit (Event : Event_Id) is
   begin
      if Event /= No_Event then
         raise Program_Error with "Unexpected programmatic backend event";
      end if;
   end Emit;

   function In_Modal (Event : Event_Id) return Boolean is
      pragma Unreferenced (Event);
   begin
      return False;
   end In_Modal;

   procedure Check (Condition : Boolean; Text : String) is
   begin
      if not Condition then raise Program_Error with Text; end if;
   end Check;

   function U (Text : String) return Ada.Strings.Unbounded.Unbounded_String
     renames Ada.Strings.Unbounded.To_Unbounded_String;

   procedure Run is
      D : constant not null access Driver_Type'Class := NAT.GUI.Backend.Selected.Driver;
   begin
      Check (Backend_Error'Identity /= GUI_Error'Identity, "Backend error identity");
      D.Driver_Set_Event_Callbacks (Emit'Access, In_Modal'Access);
      declare
         App : Application_Type'Class := D.Application_Create;
         Win : Window_Type'Class := D.Window_Create (App, "Backend contract", 400, 300);
         Bar : Menu_Bar_Type'Class := D.Menu_Bar_Create (Win);
         Menu : Menu_Type'Class := D.Menu_Create (Bar, "File");
         Menu_Item : Menu_Item_Type'Class := D.Menu_Item_Create (Menu, "Close", 1);
         Dialog : Dialog_Type'Class := D.Dialog_Create (Win, "Modal", 300, 180);
      begin
         App.Application_Stop; -- No active loop: harmless.
         App.Application_Run; -- No visible windows: return immediately.
         App.Application_Stop;
         Check (App.Object_Is_Alive and Win.Object_Is_Alive, "Idle stop destroyed objects");
         Menu.Menu_Add_Separator;
         Dialog.Dialog_Add_Response_Button ("OK", Accepted);
         -- A layout may be set after independent native menus/response buttons.
         Win.Container_Set_Layout (Horizontal, 5, 4, 1);
         Dialog.Container_Set_Layout (Grid, 8, 4, 2);
         Win.Widget_Set_Minimum_Size (200, 150);
         Win.Window_Begin_Update;
         Win.Window_Begin_Update;
         Win.Window_End_Update;
         Win.Window_End_Update;
         declare
            Panel : Panel_Type'Class := D.Panel_Create (Win, Expand => False);
         begin
            Panel.Container_Set_Layout (Vertical, 0, 4, 1);
            declare
               Label : Label_Type'Class := D.Label_Create (Panel, "Initial");
               Button : Button_Type'Class := D.Button_Create (Panel, "Action", 2);
               Input : Entry_Type'Class := D.Entry_Create (Dialog, "", 3);
               Check_Box : Checkbox_Type'Class := D.Checkbox_Create (Dialog, "Active", False, 4);
               Choice : Selector_Type'Class := D.Selector_Create (Panel, 5);
               Table : Table_Type'Class := D.Table_Create (Panel, 6, 7);
               Tabs : Tab_Bar_Type'Class := D.Tab_Bar_Create (Panel, 8);
               Page : Tab_Type'Class := D.Tab_Create (Tabs, "Page");
            begin
               Check (Label.Object_Is_Alive and Button.Object_Is_Alive and Input.Object_Is_Alive, "Factory lifetime");
               Label.Label_Set_Text ("Updated");
               Label.Label_Set_Text_Alignment (Left);
               Label.Label_Set_Text_Alignment (Right);
               Button.Button_Set_Text_Alignment (Center);
               Button.Button_Set_Icon (Test_PNG_Data.PNG);
               begin
                  Button.Button_Set_Icon ((1, 2, 3));
                  raise Program_Error with "Malformed backend PNG accepted";
               exception
                  when Backend_Error => null;
               end;
               Button.Button_Set_Icon (Test_PNG_Data.Empty);
               Button.Button_Set_Icon (Test_PNG_Data.PNG);
               Label.Widget_Set_Minimum_Size (80, 20);
               Label.Widget_Set_Minimum_Size (0, 0);
               Panel.Widget_Set_Expansion (True, False);
               Label.Widget_Set_Expansion (False, False);
               Input.Widget_Set_Expansion (True, False);
               Check_Box.Widget_Set_Expansion (False, True);
               Check_Box.Widget_Set_Expansion (True, False);
               Check (Label.Label_Get_Text = "Updated", "Label text");
               Input.Entry_Set_Text ("Entry");
               Check (Input.Entry_Get_Text = "Entry", "Entry text");
               Check_Box.Checkbox_Set_Checked (True);
               Check (Check_Box.Checkbox_Is_Checked, "Checkbox state");
               Choice.Selector_Add_Item ("First");
               Choice.Selector_Add_Item ("Second");
               Choice.Selector_Set_Selected (2);
               Choice.Selector_Add_Item ("Third");
               Check (Choice.Selector_Get_Selected = 2, "Selector preserves selection");
               Choice.Selector_Clear;
               Check (Choice.Selector_Get_Selected = No_Item, "Selector clears selection");

               Table.Table_Add_Column ("Name", 80);
               Table.Table_Add_Column ("Value", 80);
               Table.Table_Add_Row ((5 => U ("a"), 6 => U ("b")));
               Table.Table_Add_Row ((1 => U ("c"), 2 => U ("d")));
               Table.Table_Select_Row (2);
               Table.Table_Set_Column_Title (2, "Updated");
               Check (Table.Table_Selected_Row = 2 and Table.Table_Row_Count = 2,
                      "Header rename preserves rows and selection");
               begin
                  Table.Table_Set_Column_Title (3, "Invalid");
                  raise Program_Error with "Invalid header accepted";
               exception
                  when Backend_Error => null;
               end;
               Table.Table_Remove_Row (1);
               Check (Table.Table_Selected_Row = 1 and Table.Table_Get_Cell (1, 2) = "d",
                      "Table positional cells and selection");
               begin
                  Table.Table_Add_Row ((1 => U ("invalid")));
                  raise Program_Error with "Invalid cell count accepted";
               exception
                  when Backend_Error => null;
               end;
               Check (Table.Table_Row_Count = 1 and Table.Table_Selected_Row = 1, "Invalid row is atomic");
               Table.Table_Clear;
               Check (Table.Table_Column_Count = 2 and Table.Table_Row_Count = 0
                      and Table.Table_Selected_Row = No_Row, "Table clear");

               Page.Container_Set_Layout (Grid, 2, 2, 2);
               Check (Tabs.Tab_Bar_Get_Selected = 1, "Initial tab");
               Page.Object_Destroy;
               Check (Tabs.Tab_Bar_Get_Selected = No_Tab, "Empty tab bar");
               begin
                  Panel.Container_Set_Layout (Grid, 2, 2, 2);
                  raise Program_Error with "Layout changed with live children";
               exception
                  when Backend_Error => null;
               end;
               begin
                  Dialog.Dialog_End_Modal (Cancelled);
                  raise Program_Error with "Inactive dialog ended";
               exception
                  when Backend_Error => null;
               end;
               begin
                  Dialog.Widget_Show;
                  raise Program_Error with "Modeless custom dialog shown";
               exception
                  when Backend_Error => null;
               end;
               Label.Object_Destroy;
               Label.Object_Destroy;
               Check (not Label.Object_Is_Alive, "Idempotent destroy");
               begin
                  Label.Label_Set_Text ("Dead");
                  raise Program_Error with "Destroyed object accepted";
               exception
                  when Backend_Error => null;
               end;
               Tabs.Object_Destroy;
               Table.Object_Destroy;
               Choice.Object_Destroy;
               Check_Box.Object_Destroy;
               Input.Object_Destroy;
               Button.Object_Destroy;
            end;
            Panel.Object_Destroy;
            begin
               declare
                  Dead_Child : Label_Type'Class := D.Label_Create (Panel, "Invalid");
               begin
                  Dead_Child.Object_Destroy;
                  raise Program_Error with "Destroyed parent accepted";
               end;
            exception
               when Backend_Error => null;
            end;
         end;
         Dialog.Object_Destroy;
         Menu_Item.Object_Destroy;
         Menu.Object_Destroy;
         Bar.Object_Destroy;
         Win.Object_Destroy;
         App.Object_Destroy;
         Check (not App.Object_Is_Alive, "Application destroy");
      end;
      Ada.Text_IO.Put_Line ("Object backend contract tests passed");
   end Run;
end NAT.GUI.Test_Backend_Contract;
