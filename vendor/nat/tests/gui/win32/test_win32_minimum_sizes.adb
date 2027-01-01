with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Layout;

procedure Test_Win32_Minimum_Sizes is
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   subtype Word is SSE.Integer_Address;
   use type C.int;
   use type C.long;
   use type System.Address;

   type Rect is record
      Left, Top, Right, Bottom : C.long;
   end record with Convention => C;
   type Point is record
      X, Y : C.long;
   end record with Convention => C;
   type Min_Max_Info is record
      Reserved, Max_Size, Max_Position, Min_Track_Size, Max_Track_Size : Point;
   end record with Convention => C;

   function Find_Window (Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowW";
   function Find_Child (Parent, After, Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowExW";
   function Is_Visible (Target : System.Address) return C.int
     with Import, Convention => C, External_Name => "IsWindowVisible";
   function Window_Rect (Target : System.Address; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetWindowRect";
   function Client_Rect (Target : System.Address; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetClientRect";
   function Send_Message (Target : System.Address; Message : C.unsigned;
                          W_Param, L_Param : Word) return Word
     with Import, Convention => C, External_Name => "SendMessageW";

   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Caption : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT Win32 minimum sizes"));
   Label_Class : aliased constant C.wchar_array := C.To_C (Wide_String'("STATIC"));
   First_Text : aliased constant C.wchar_array := C.To_C (Wide_String'("First"));
   Second_Text : aliased constant C.wchar_array := C.To_C (Wide_String'("Second"));

   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Host, Left_Panel, Grid_Panel : NAT.GUI.Panels.Panel_Type;
   First, Second : NAT.GUI.Labels.Label_Type;
   Frame, Host_Handle, Left_Handle, Grid_Handle, First_Handle, Second_Handle : System.Address;
   Area, A, B : aliased Rect;
   Native_Default : Point;

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;

   function Minimum_Tracking_Size return Point is
      Limits : aliased Min_Max_Info := (others => (0, 0));
      Ignored : constant Word := Send_Message (Frame, 16#0024#, 0, SSE.To_Integer (Limits'Address));
      pragma Unreferenced (Ignored);
   begin
      return Limits.Min_Track_Size;
   end Minimum_Tracking_Size;

   procedure Check_Geometry (Left_Width, Cell_Width, Cell_Height : Positive) is
      L, F, S : aliased Rect;
   begin
      Check (Window_Rect (Left_Handle, L'Access) /= 0, "Left panel geometry");
      Check (Window_Rect (First_Handle, F'Access) /= 0, "First cell geometry");
      Check (Window_Rect (Second_Handle, S'Access) /= 0, "Second cell geometry");
      Check (L.Right - L.Left >= C.long (Left_Width), "Expanding panel minimum width lost");
      Check (F.Right - F.Left >= C.long (Cell_Width)
             and S.Right - S.Left >= C.long (Cell_Width), "Grid minimum width lost");
      Check (F.Bottom - F.Top >= C.long (Cell_Height)
             and S.Bottom - S.Top >= C.long (Cell_Height), "Grid minimum height lost");
      Check (F.Right <= S.Left and L.Right <= F.Left, "Layout overlaps");
      Check (Client_Rect (Frame, Area'Access) /= 0, "Client geometry unavailable");
      Check (Area.Right - Area.Left >= C.long (Left_Width + 2 * Cell_Width + 16),
             "Window did not grow to contain the minimum sizes");
   end Check_Geometry;
begin
   App.Create;
   Window.Create (App, "NAT Win32 minimum sizes", 360, 240);
   Frame := Find_Window (Class_Name'Address, Caption'Address);
   Check (Frame /= System.Null_Address, "Native test frame missing");
   Native_Default := Minimum_Tracking_Size;
   Window.Set_Minimum_Size (420, 260);
   Check (Is_Visible (Frame) = 0, "Setting minimum size showed hidden frame");

   Host.Create (Window);
   Host.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 4, Spacing => 4);
   Left_Panel.Create (Host);
   Left_Panel.Set_Minimum_Size (180, 90);
   Grid_Panel.Create (Host);
   Grid_Panel.Set_Layout (NAT.GUI.Layout.Grid, Padding => 4, Spacing => 4, Columns => 2);
   First.Create (Grid_Panel, "First");
   Second.Create (Grid_Panel, "Second");
   First.Set_Minimum_Size (120, 60);
   Second.Set_Minimum_Size (150, 100);

   Window.Show;
   Check (Client_Rect (Frame, Area'Access) /= 0
          and then Area.Right - Area.Left >= 420 and then Area.Bottom - Area.Top >= 260,
          "Explicit minimum client dimensions were not enforced");
   Host_Handle := Find_Child (Frame, System.Null_Address, Class_Name'Address, System.Null_Address);
   Check (Host_Handle /= System.Null_Address, "Host panel missing");
   Left_Handle := Find_Child (Host_Handle, System.Null_Address, Class_Name'Address, System.Null_Address);
   Check (Left_Handle /= System.Null_Address, "Left panel missing");
   Grid_Handle := Find_Child (Host_Handle, Left_Handle, Class_Name'Address, System.Null_Address);
   Check (Grid_Handle /= System.Null_Address, "Grid panel missing");
   -- FindWindowEx enumerates native Z-order, not NAT's insertion order.
   if Find_Child (Grid_Handle, System.Null_Address, Label_Class'Address, First_Text'Address) = System.Null_Address then
      declare
         Previous_Left : constant System.Address := Left_Handle;
      begin
         Left_Handle := Grid_Handle;
         Grid_Handle := Previous_Left;
      end;
   end if;
   First_Handle := Find_Child (Grid_Handle, System.Null_Address, Label_Class'Address, First_Text'Address);
   Second_Handle := Find_Child (Grid_Handle, System.Null_Address, Label_Class'Address, Second_Text'Address);
   Check (First_Handle /= System.Null_Address and Second_Handle /= System.Null_Address, "Grid cells missing");
   Check_Geometry (180, 150, 100);
   declare
      Minimum : constant Point := Minimum_Tracking_Size;
   begin
      Check (Minimum.X >= 504 and Minimum.Y >= 260, "Native resize tracking limits missing");
   end;

   -- Live changes must be applied without an additional Show or resize.
   Left_Panel.Set_Minimum_Size (220, 100);
   Second.Set_Minimum_Size (170, 110);
   Check_Geometry (220, 170, 110);

   -- No resize until the outer update batch ends.
   Check (Window_Rect (Frame, A'Access) /= 0, "Frame geometry before update");
   Window.Begin_Update;
   Window.Begin_Update;
   Left_Panel.Set_Minimum_Size (280, 100);
   Second.Set_Minimum_Size (200, 140);
   Window.End_Update;
   Check (Window_Rect (Frame, B'Access) /= 0 and then A = B, "Nested batch resized early");
   Window.End_Update;
   Check_Geometry (280, 200, 140);

   -- Reset both explicit and inherited limits. Resizing is not forced
   -- downward, but the backend must stop advertising the removed limits.
   Window.Set_Minimum_Size (0, 0);
   Left_Panel.Set_Minimum_Size (0, 0);
   First.Set_Minimum_Size (0, 0);
   Second.Set_Minimum_Size (0, 0);
   declare
      Minimum : constant Point := Minimum_Tracking_Size;
   begin
      Check (Minimum = Native_Default, "Reset did not restore native tracking defaults");
   end;
   -- Explicit expansion overrides the old equal-cell fill behavior.
   First.Set_Expansion (False, False);
   Second.Set_Expansion (True, False);
   Check (Window_Rect (First_Handle, A'Access) /= 0
          and then Window_Rect (Second_Handle, B'Access) /= 0,
          "Expansion geometry unavailable");
   Check (A.Right - A.Left < B.Right - B.Left, "Fixed label still fills the grid cell");
   First.Set_Expansion (True, True);
   Check (Window_Rect (First_Handle, A'Access) /= 0,
          "Expanded label geometry unavailable");
   Check (A.Right - A.Left = B.Right - B.Left
          and then A.Bottom - A.Top > B.Bottom - B.Top,
          "Independent expansion axes not applied");
   App.Destroy;
   Ada.Text_IO.Put_Line ("Win32 minimum-size tests passed");
end Test_Win32_Minimum_Sizes;
