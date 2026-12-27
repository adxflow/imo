with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Layout;

procedure Test_Win32_Updates is
   package C renames Interfaces.C;
   subtype Word is System.Storage_Elements.Integer_Address;
   use type C.int;
   use type C.long;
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
   type Rect is record
      Left, Top, Right, Bottom : C.long;
   end record with Convention => C;
   function Window_Rect (Target : System.Address; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetWindowRect";

   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Caption : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT Win32 update regression"));
   Other_Caption : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT unrelated window"));
   Label_Class : aliased constant C.wchar_array := C.To_C (Wide_String'("STATIC"));
   Label_Text : aliased constant C.wchar_array := C.To_C (Wide_String'("After update"));
   App : NAT.Application.Application_Type;
   Window, Other : NAT.Windows.Window_Type;
   Panel : NAT.Panels.Panel_Type;
   Label : NAT.Labels.Label_Type;
   Frame, Other_Frame, Panel_Handle, Label_Handle : System.Address;
   Area : aliased Rect;
   Ignored : Word;
   pragma Unreferenced (Ignored);

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;
begin
   App.Create;
   Window.Create (App, "NAT Win32 update regression", 500, 300);
   Other.Create (App, "NAT unrelated window", 400, 200);
   Frame := Find_Window (Class_Name'Address, Caption'Address);
   Other_Frame := Find_Window (Class_Name'Address, Other_Caption'Address);
   Check (Frame /= System.Null_Address and Other_Frame /= System.Null_Address,
          "Native test frames missing");
   Window.Begin_Update;
   Window.End_Update;
   Check (Is_Visible (Frame) = 0, "Batch showed initially hidden frame");
   Panel.Create (Window);
   Label.Create (Panel, "Before update");
   Window.Show;
   Other.Show;
   Check (Is_Visible (Frame) /= 0 and Is_Visible (Other_Frame) /= 0, "Initial visibility");
   Window.Begin_Update;
   Window.Begin_Update;
   Check (Is_Visible (Frame) = 0 and Is_Visible (Other_Frame) /= 0,
          "Native suspension must be per frame");
   Panel.Destroy;
   Check (not Label.Is_Alive, "Old child survived page rebuild");
   Panel.Create (Window);
   Panel.Set_Layout (NAT.Layout.Vertical);
   Label.Create (Panel, "After update");
   Label.Set_Font_Size (14);
   Panel.Show;
   Window.Show;
   Window.End_Update;
   Check (Is_Visible (Frame) = 0, "Nested batch thawed early");
   Window.End_Update;
   Check (Is_Visible (Frame) /= 0, "Outer batch did not thaw");
   Check (Label.Is_Alive and Label.Get_Text = "After update", "Rebuild lost content");
   Panel_Handle := Find_Child (Frame, System.Null_Address, Class_Name'Address, System.Null_Address);
   Check (Panel_Handle /= System.Null_Address, "New panel missing");
   Label_Handle := Find_Child (Panel_Handle, System.Null_Address, Label_Class'Address, Label_Text'Address);
   Check (Label_Handle /= System.Null_Address, "New label missing");
   Check (Window_Rect (Label_Handle, Area'Access) /= 0, "Native geometry unavailable");
   Check (Area.Right - Area.Left > 200 and Area.Bottom > Area.Top, "Final layout was not applied");

   -- Close while frozen: End_Update must not restore a hidden frame.
   Window.Begin_Update;
   Ignored := Send_Message (Frame, 16#0010#, 0, 0); -- WM_CLOSE
   Window.End_Update;
   Check (Is_Visible (Frame) = 0, "End_Update reopened closed window");
   Window.Show;
   Check (Is_Visible (Frame) /= 0, "Closed window cannot be shown again");

   Window.Begin_Update;
   Window.Destroy;
   Check (not Label.Is_Alive and Find_Window (Class_Name'Address, Caption'Address) = System.Null_Address,
          "Destroy while frozen left native child/frame");
   Check (Is_Visible (Other_Frame) /= 0, "Unrelated frame was suspended");
   App.Destroy;
   Ada.Text_IO.Put_Line ("Win32 update batching tests passed");
end Test_Win32_Updates;
