with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.GUI.Backend.Selected;

package body NAT.GUI.Test_Win32_Updates is
   use NAT.GUI.Backend;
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
   procedure Emit (Event : Event_Id) is
   begin
      if Event /= No_Event then raise Program_Error with "Unexpected programmatic event"; end if;
   end Emit;

   function In_Modal (Event : Event_Id) return Boolean is
      pragma Unreferenced (Event);
   begin
      return False;
   end In_Modal;

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;

   procedure Run is
      D : constant not null access Driver_Type'Class := NAT.GUI.Backend.Selected.Driver;
      Frame, Other_Frame, Panel_Handle, Label_Handle : System.Address;
      Area : aliased Rect;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      D.Driver_Set_Event_Callbacks (Emit'Access, In_Modal'Access);
      declare
         App : Application_Type'Class := D.Application_Create;
         Window : Window_Type'Class := D.Window_Create (App, "NAT Win32 update regression", 500, 300);
         Other : Window_Type'Class := D.Window_Create (App, "NAT unrelated window", 400, 200);
      begin
         Frame := Find_Window (Class_Name'Address, Caption'Address);
         Other_Frame := Find_Window (Class_Name'Address, Other_Caption'Address);
         Check (Frame /= System.Null_Address and Other_Frame /= System.Null_Address,
                "Native test frames missing");
         Window.Window_Begin_Update;
         Window.Window_End_Update;
         Check (Is_Visible (Frame) = 0, "Batch showed initially hidden frame");
         declare
            Panel : Panel_Type'Class := D.Panel_Create (Window);
            Label : Label_Type'Class := D.Label_Create (Panel, "Before update");
         begin
            Window.Widget_Show;
            Other.Widget_Show;
            Check (Is_Visible (Frame) /= 0 and Is_Visible (Other_Frame) /= 0, "Initial visibility");
            Window.Window_Begin_Update;
            Window.Window_Begin_Update;
            -- Inspect the Win32 WM_SETREDRAW state, not the logical visibility.
            Check (Is_Visible (Frame) = 0 and Is_Visible (Other_Frame) /= 0,
                   "Native suspension must be per frame");
            -- A direct backend client must destroy the children first.
            Label.Object_Destroy;
            Panel.Object_Destroy;
            Check (not Label.Object_Is_Alive and not Panel.Object_Is_Alive, "Old child survived page rebuild");
         end;
         declare
            Panel : Panel_Type'Class := D.Panel_Create (Window);
         begin
            Panel.Container_Set_Layout (Vertical, 4, 4, 1);
            declare
               Label : Label_Type'Class := D.Label_Create (Panel, "After update");
            begin
               Label.Widget_Set_Font_Size (14);
               Panel.Widget_Show;
               Window.Widget_Show;
               Window.Window_End_Update;
               Check (Is_Visible (Frame) = 0, "Nested batch thawed early");
               Window.Window_End_Update;
               Check (Is_Visible (Frame) /= 0, "Outer batch did not thaw");
               Check (Label.Object_Is_Alive and Label.Label_Get_Text = "After update", "Rebuild lost content");
               Panel_Handle := Find_Child (Frame, System.Null_Address, Class_Name'Address, System.Null_Address);
               Check (Panel_Handle /= System.Null_Address, "New panel missing");
               Label_Handle := Find_Child (Panel_Handle, System.Null_Address, Label_Class'Address, Label_Text'Address);
               Check (Label_Handle /= System.Null_Address, "New label missing");
               Check (Window_Rect (Label_Handle, Area'Access) /= 0, "Native geometry unavailable");
               Check (Area.Right - Area.Left > 200 and Area.Bottom > Area.Top, "Final layout was not applied");
               Window.Window_Begin_Update;
               Ignored := Send_Message (Frame, 16#0010#, 0, 0); -- WM_CLOSE
               Window.Window_End_Update;
               Check (Is_Visible (Frame) = 0, "End_Update reopened closed window");
               Window.Widget_Show;
               Check (Is_Visible (Frame) /= 0, "Closed window cannot be shown again");
               Window.Window_Begin_Update;
               Label.Object_Destroy;
               Panel.Object_Destroy;
               Window.Object_Destroy;
               Check (not Label.Object_Is_Alive and Find_Window (Class_Name'Address, Caption'Address) = System.Null_Address,
                      "Destroy while frozen left native child/frame");
            end;
         end;
         Check (Is_Visible (Other_Frame) /= 0, "Unrelated frame was suspended");
         Other.Object_Destroy;
         App.Object_Destroy;
      end;
      Ada.Text_IO.Put_Line ("Win32 update batching tests passed");
   end Run;
end NAT.GUI.Test_Win32_Updates;
