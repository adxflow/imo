with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Tabs;
with NAT.GUI.Labels;
with NAT.GUI.Buttons;

procedure Test_Win32_Tabs is
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   subtype Word is SSE.Integer_Address;
   use type C.int;
   use type System.Address;

   function Find_Window (Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowW";
   function Find_Child (Parent, After, Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowExW";
   function Is_Visible (Target : System.Address) return C.int
     with Import, Convention => C, External_Name => "IsWindowVisible";
   function Send_Message (Target : System.Address; Message : C.unsigned;
                          W_Param, L_Param : Word) return Word
     with Import, Convention => C, External_Name => "SendMessageW";
   function Post_Message (Target : System.Address; Message : C.unsigned;
                          W_Param, L_Param : Word) return C.int
     with Import, Convention => C, External_Name => "PostMessageW";
   function Queue_Button (Count : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_test_queue_button";

   type Notify_Header is record
      Source : System.Address;
      Id : Word;
      Code : C.unsigned;
   end record with Convention => C;

   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Caption : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT Win32 tab regression"));
   Tab_Class : aliased constant C.wchar_array := C.To_C (Wide_String'("SysTabControl32"));
   First_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("First"));
   Second_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Second"));
   Third_Title : aliased constant C.wchar_array := C.To_C (Wide_String'("Third"));
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Frame, Native_Bar, First_Page, Second_Page, Third_Page : System.Address;

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;

   type Notebook_Type is new NAT.GUI.Tabs.Tab_Bar_Type with record
      Changes : Natural := 0;
   end record;
   overriding procedure On_Change (Item : in out Notebook_Type);
   overriding procedure On_Change (Item : in out Notebook_Type) is
   begin
      Item.Changes := Item.Changes + 1;
      Check (Item.Get_Selected = 2, "Native tab event selection");
   end On_Change;

   type Switch_Button is new NAT.GUI.Buttons.Button_Type with null record;
   overriding procedure On_Click (Item : in out Switch_Button);
   overriding procedure On_Click (Item : in out Switch_Button) is
      pragma Unreferenced (Item);
      Notification : aliased Notify_Header :=
        (Source => Native_Bar, Id => 0, Code => 16#FFFF_FDD9#); -- TCN_SELCHANGE
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      -- Reproduce the native selection/notification sequence in the active
      -- message loop. A synchronous WM_NOTIFY keeps the pointer valid.
      Ignored := Send_Message (Native_Bar, 16#130C#, 1, 0); -- TCM_SETCURSEL (zero based)
      Ignored := Send_Message (Frame, 16#004E#, 0, SSE.To_Integer (Notification'Address));
      Check (Post_Message (Frame, 16#0010#, 0, 0) /= 0, "Queue close");
   end On_Click;

   Tabs : Notebook_Type;
   First, Second, Third : NAT.GUI.Tabs.Tab_Type;
   Label : NAT.GUI.Labels.Label_Type;
   Trigger : Switch_Button;
begin
   App.Create;
   Window.Create (App, "NAT Win32 tab regression", 500, 300);
   Tabs.Create (Window);
   Check (Tabs.Get_Selected = 0, "Empty tabs");
   First.Create (Tabs, "First");
   Second.Create (Tabs, "Second");
   Third.Create (Tabs, "Third");
   Label.Create (Second, "Content");
   Trigger.Create (Window, "Trigger");
   Window.Show;
   Frame := Find_Window (Class_Name'Address, Caption'Address);
   Check (Frame /= System.Null_Address, "Native test frame missing");
   Native_Bar := Find_Child (Frame, System.Null_Address, Tab_Class'Address, System.Null_Address);
   Check (Native_Bar /= System.Null_Address, "Native tab bar missing");
   First_Page := Find_Child (Native_Bar, System.Null_Address, Class_Name'Address, First_Title'Address);
   Second_Page := Find_Child (Native_Bar, System.Null_Address, Class_Name'Address, Second_Title'Address);
   Third_Page := Find_Child (Native_Bar, System.Null_Address, Class_Name'Address, Third_Title'Address);
   Check (First_Page /= System.Null_Address and Second_Page /= System.Null_Address
          and Third_Page /= System.Null_Address, "Native tab pages missing");
   Check (Tabs.Get_Selected = 1 and Is_Visible (First_Page) /= 0
          and Is_Visible (Second_Page) = 0 and Is_Visible (Third_Page) = 0, "Initial page visibility");
   Tabs.Set_Selected (2);
   First.Show;
   Check (Is_Visible (First_Page) = 0 and Is_Visible (Second_Page) /= 0, "Hidden page was shown");
   begin
      Tabs.Set_Selected (4);
      raise Program_Error with "Invalid tab selection accepted";
   exception when NAT.GUI.GUI_Error => null;
   end;
   Check (Tabs.Get_Selected = 2, "Invalid selection changed state");
   First.Destroy;
   Check (Tabs.Get_Selected = 1 and Is_Visible (Second_Page) /= 0
          and Label.Is_Alive, "Deleting preceding tab lost selection");
   Tabs.Set_Selected (2);
   Third.Destroy;
   Check (Tabs.Get_Selected = 1 and Is_Visible (Second_Page) /= 0, "Deleting selection lost adjacent page");
   Third.Create (Tabs, "Third");
   Third_Page := Find_Child (Native_Bar, System.Null_Address, Class_Name'Address, Third_Title'Address);
   Check (Third_Page /= System.Null_Address and Tabs.Get_Selected = 1 and Is_Visible (Third_Page) = 0,
          "Appending a tab changed selection");
   Check (Queue_Button (1) /= 0, "Queue native selection");
   App.Run;
   Check (Tabs.Changes = 1 and Tabs.Get_Selected = 2, "Native change or silent setter behavior");
   Window.Show;
   Check (Is_Visible (Second_Page) = 0 and Is_Visible (Third_Page) /= 0, "Native selection did not switch pages");
   Second.Destroy;
   Third.Destroy;
   Check (Tabs.Get_Selected = 0 and not Label.Is_Alive, "Last tab removal/lifetime");
   App.Destroy;
   Ada.Text_IO.Put_Line ("Win32 tab tests passed");
end Test_Win32_Tabs;
