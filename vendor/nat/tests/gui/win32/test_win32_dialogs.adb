with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Buttons;
with NAT.GUI.Dialogs;
with NAT.GUI.Entries;

procedure Test_Win32_Dialogs is
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   package D renames NAT.GUI.Dialogs;
   subtype Word is SSE.Integer_Address;
   use type C.int;
   use type System.Address;
   use type D.Dialog_Result_Type;

   type Native_Point is record
      X, Y : C.long;
   end record with Convention => C;
   type Native_Message is record
      Target : System.Address;
      Message : C.unsigned;
      W_Param, L_Param : Word;
      Time : C.unsigned;
      Position : Native_Point;
      Reserved : C.unsigned;
   end record with Convention => C;

   function Find_Window (Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowW";
   function Find_Child (Parent, After, Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowExW";
   function Is_Visible (Target : System.Address) return C.int
     with Import, Convention => C, External_Name => "IsWindowVisible";
   function Is_Enabled (Target : System.Address) return C.int
     with Import, Convention => C, External_Name => "IsWindowEnabled";
   function Enable_Window (Target : System.Address; Enabled : C.int) return C.int
     with Import, Convention => C, External_Name => "EnableWindow";
   function Post_Message (Target : System.Address; Message : C.unsigned;
                          W_Param, L_Param : Word) return C.int
     with Import, Convention => C, External_Name => "PostMessageW";
   function Peek_Message (Item : access Native_Message; Target : System.Address;
                          Minimum, Maximum, Remove : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "PeekMessageW";

   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Owner_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT modal owner"));
   Other_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT disabled window"));
   Dialog_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT custom dialog test"));
   Button_Class : aliased constant C.wchar_array := C.To_C (Wide_String'("BUTTON"));
   Accept_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Accept"));
   Cancel_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Cancel"));
   Action_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Action"));
   Open_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Open"));
   App : NAT.GUI.Application.Application_Type;
   Window, Other : NAT.GUI.Windows.Window_Type;
   Dialog : D.Dialog_Type;
   Field : NAT.GUI.Entries.Entry_Type;
   Owner, Other_Frame, Modal_Frame, Accept_Button, Cancel_Button, Action_Handle, Open_Handle : System.Address;
   Handler_Failure : exception;
   Ignored : C.int;
   pragma Unreferenced (Ignored);

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;

   procedure Queue_Click (Frame, Button : System.Address) is
   begin
      Check (Post_Message (Frame, 16#0111#, 0, SSE.To_Integer (Button)) /= 0, "Queue button command");
   end Queue_Click;

   procedure Queue_Close (Frame : System.Address) is
   begin
      Check (Post_Message (Frame, 16#0010#, 0, 0) /= 0, "Queue close");
   end Queue_Close;

   procedure Clear_Fallback_Close (Frame : System.Address) is
      Message : aliased Native_Message;
   begin
      -- If the preceding command succeeded, discard the unprocessed
      -- fallback close before reusing the modal in its next test.
      while Peek_Message (Message'Access, Frame, 16#0010#, 16#0010#, 1) /= 0 loop
         null;
      end loop;
   end Clear_Fallback_Close;

   procedure Check_Restored is
   begin
      Check (Is_Visible (Modal_Frame) = 0 and Is_Enabled (Owner) /= 0
             and Is_Enabled (Other_Frame) = 0 and Dialog.Is_Alive and Field.Is_Alive,
             "Modal cleanup, owner state or lifetime");
   end Check_Restored;

   type Action_Kind is (Accept_Form, Fail, Stop);
   type Modal_Button is new NAT.GUI.Buttons.Button_Type with record
      Action : Action_Kind := Accept_Form;
      Count : Natural := 0;
   end record;
   overriding procedure On_Click (Item : in out Modal_Button);
   overriding procedure On_Click (Item : in out Modal_Button) is
   begin
      Check (Is_Enabled (Owner) = 0 and Is_Enabled (Other_Frame) = 0, "Modal did not block other windows");
      Item.Count := Item.Count + 1;
      Field.Set_Text ("Retained");
      case Item.Action is
         when Accept_Form => Dialog.End_Modal (D.Accepted);
         when Fail => raise Handler_Failure with "Win32 modal callback";
         when Stop => App.Stop;
      end case;
   end On_Click;
   Action : Modal_Button;

   type Open_Button is new NAT.GUI.Buttons.Button_Type with record
      Count : Natural := 0;
   end record;
   overriding procedure On_Click (Item : in out Open_Button);
   overriding procedure On_Click (Item : in out Open_Button) is
   begin
      Item.Count := Item.Count + 1;
      Check (Dialog.Show_Modal = D.Cancelled, "Stop did not cancel nested modal");
      Check_Restored;
   end On_Click;
   Open : Open_Button;
begin
   App.Create;
   Window.Create (App, "NAT modal owner", 400, 300);
   Other.Create (App, "NAT disabled window", 400, 300);
   Open.Create (Window, "Open");
   Dialog.Create (Window, "NAT custom dialog test", 320, 220);
   Dialog.Add_Button ("Accept", D.Accepted);
   Dialog.Add_Button ("Cancel", D.Cancelled);
   Field.Create (Dialog, "Original");
   Action.Create (Dialog, "Action");
   Window.Show;
   Other.Show;
   Owner := Find_Window (Class_Name'Address, Owner_Title'Address);
   Other_Frame := Find_Window (Class_Name'Address, Other_Title'Address);
   Modal_Frame := Find_Window (Class_Name'Address, Dialog_Title'Address);
   Check (Owner /= System.Null_Address and Other_Frame /= System.Null_Address
          and Modal_Frame /= System.Null_Address, "Native modal/owner missing");
   Ignored := Enable_Window (Other_Frame, 0);
   Accept_Button := Find_Child (Modal_Frame, System.Null_Address, Button_Class'Address, Accept_Title'Address);
   Cancel_Button := Find_Child (Modal_Frame, System.Null_Address, Button_Class'Address, Cancel_Title'Address);
   Action_Handle := Find_Child (Modal_Frame, System.Null_Address, Button_Class'Address, Action_Title'Address);
   Open_Handle := Find_Child (Owner, System.Null_Address, Button_Class'Address, Open_Title'Address);
   Check (Accept_Button /= System.Null_Address and Cancel_Button /= System.Null_Address
          and Action_Handle /= System.Null_Address and Open_Handle /= System.Null_Address,
          "Native response/content buttons missing");

   Queue_Click (Modal_Frame, Accept_Button);
   Queue_Close (Modal_Frame);
   Check (Dialog.Show_Modal = D.Accepted, "Native Accept response");
   Clear_Fallback_Close (Modal_Frame);
   Check_Restored;
   Queue_Click (Modal_Frame, Cancel_Button);
   Queue_Close (Modal_Frame);
   Check (Dialog.Show_Modal = D.Cancelled, "Native Cancel response");
   Clear_Fallback_Close (Modal_Frame);
   Check_Restored;
   Queue_Close (Modal_Frame);
   Check (Dialog.Show_Modal = D.Cancelled, "Native close response");
   Check_Restored;

   Queue_Click (Modal_Frame, Action_Handle);
   Queue_Close (Modal_Frame);
   Check (Dialog.Show_Modal = D.Accepted and Action.Count = 1 and Field.Get_Text = "Retained",
          "Standalone modal widget callback");
   Clear_Fallback_Close (Modal_Frame);
   Check_Restored;
   Action.Action := Fail;
   Queue_Click (Modal_Frame, Action_Handle);
   Queue_Close (Modal_Frame);
   begin
      if Dialog.Show_Modal = D.Accepted then null; end if;
      raise Program_Error with "Modal handler exception lost";
   exception when Handler_Failure => null;
   end;
   Clear_Fallback_Close (Modal_Frame);
   Check_Restored;

   Action.Action := Stop;
   Queue_Click (Owner, Open_Handle);
   Queue_Click (Modal_Frame, Action_Handle);
   Queue_Close (Modal_Frame);
   Queue_Close (Owner);
   Queue_Close (Other_Frame);
   App.Run;
   Clear_Fallback_Close (Modal_Frame);
   Clear_Fallback_Close (Owner);
   Clear_Fallback_Close (Other_Frame);
   Check (Open.Count = 1 and Action.Count = 3 and Is_Visible (Owner) /= 0
          and Is_Visible (Other_Frame) /= 0, "Stop failed to preserve shown windows");
   Check_Restored;

   Action.Action := Accept_Form;
   Queue_Click (Modal_Frame, Action_Handle);
   Queue_Close (Modal_Frame);
   Check (Dialog.Show_Modal = D.Accepted and Action.Count = 4, "Modal not reusable after Stop");
   Clear_Fallback_Close (Modal_Frame);
   Check_Restored;
   App.Destroy;
   Check (not Dialog.Is_Alive and not Field.Is_Alive, "Modal owner destruction");
   Ada.Text_IO.Put_Line ("Win32 native modal tests passed");
end Test_Win32_Dialogs;
