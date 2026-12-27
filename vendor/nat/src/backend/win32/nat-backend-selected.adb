with Ada.Containers.Vectors;
with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding.Conversions;
with Interfaces.C;
with System;
with System.Storage_Elements;
with System.Address_To_Access_Conversions;
with NAT.Core.Lifetime;

package body NAT.Backend.Selected is
   -- Windows x64 uses the C ABI for Win32 calls and callbacks.
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   package UTF renames Ada.Strings.UTF_Encoding.Conversions;
   subtype HWND is System.Address;
   subtype Word is SSE.Integer_Address;
   use type Ada.Containers.Count_Type;
   use type C.int;
   use type C.long;
   use type C.unsigned;
   use type C.unsigned_short;
   use type SSE.Integer_Address;
   use type System.Address;
   use type Layout.Layout_Type;
   use type Styles.Font_Weight_Type;

   -- Native API imports (Unicode entry points).
   type Window_Procedure is access function
     (Target : HWND; Message : C.unsigned; W_Param, L_Param : Word)
      return Word with Convention => C;

   type Window_Class is record
      Style : C.unsigned;
      Proc : Window_Procedure;
      Class_Extra, Window_Extra : C.int;
      Instance, Icon, Cursor, Background, Menu_Name, Class_Name : System.Address;
   end record with Convention => C;

   type Rect is record
      Left, Top, Right, Bottom : C.long;
   end record with Convention => C;

   -- DRAWITEMSTRUCT (Win64 C ABI): paint only explicitly styled native buttons.
   type Draw_Item is record
      Control_Kind, Control_Id, Item_Id, Action, State : C.unsigned;
      Target, DC : System.Address;
      Area : Rect;
      Data : Word;
   end record with Convention => C;
   package Draw_Access is new System.Address_To_Access_Conversions (Draw_Item);

   type Native_Point is record
      X, Y : C.long;
   end record with Convention => C;

   type Native_Message is record
      Target : HWND;
      Message : C.unsigned;
      W_Param, L_Param : Word;
      Time : C.unsigned;
      Position : Native_Point;
      Reserved : C.unsigned;
   end record with Convention => C;

   type Common_Controls is record
      Size, Classes : C.unsigned;
   end record with Convention => C;

   -- Win64 ABI layouts for the Unicode list-view messages.
   type LV_Item is record
      Mask : C.unsigned := 0;
      Index, Subitem : C.int := 0;
      State, State_Mask : C.unsigned := 0;
      Text : System.Address := System.Null_Address;
      Text_Max, Image : C.int := 0;
      Param : Word := 0;
      Indent, Group_Id : C.int := 0;
      Columns : C.unsigned := 0;
      Column_Ptr, Format_Ptr : System.Address := System.Null_Address;
      Group_Index : C.int := 0;
   end record with Convention => C;

   type LV_Column is record
      Mask : C.unsigned := 0;
      Format, Width : C.int := 0;
      Text : System.Address := System.Null_Address;
      Text_Max, Subitem, Image, Order, Min_Width, Default_Width, Ideal_Width : C.int := 0;
   end record with Convention => C;

   type Notify_Header is record
      Source : HWND;
      Id : Word;
      Code : C.unsigned;
   end record with Convention => C;

   type List_Notification is record
      Header : Notify_Header;
      Index, Subitem : C.int;
      New_State, Old_State, Changed : C.unsigned;
      Point : Native_Point;
      Param : Word;
   end record with Convention => C;
   package Header_Access is new System.Address_To_Access_Conversions (Notify_Header);
   package List_Access is new System.Address_To_Access_Conversions (List_Notification);

   function Init_Controls (Item : access Common_Controls) return C.int
     with Import, Convention => C, External_Name => "InitCommonControlsEx";
   function Native_Create_Menu return System.Address
     with Import, Convention => C, External_Name => "CreateMenu";
   function Native_Create_Popup return System.Address
     with Import, Convention => C, External_Name => "CreatePopupMenu";
   function Native_Set_Menu (Target : HWND; Menu : System.Address) return C.int
     with Import, Convention => C, External_Name => "SetMenu";
   function Native_Draw_Menu (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "DrawMenuBar";
   function Native_Append_Menu (Menu : System.Address; Flags : C.unsigned;
      Id : Word; Text : System.Address) return C.int
     with Import, Convention => C, External_Name => "AppendMenuW";
   function Native_Destroy_Menu (Menu : System.Address) return C.int
     with Import, Convention => C, External_Name => "DestroyMenu";
   function Native_Delete_Menu (Menu : System.Address; Position, Flags : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "DeleteMenu";
   function Native_Menu_Count (Menu : System.Address) return C.int
     with Import, Convention => C, External_Name => "GetMenuItemCount";
   function Native_Submenu (Menu : System.Address; Position : C.int) return System.Address
     with Import, Convention => C, External_Name => "GetSubMenu";

   function Register_Class (Item : access Window_Class) return C.unsigned_short
     with Import, Convention => C, External_Name => "RegisterClassW";
   function Last_Error return C.unsigned
     with Import, Convention => C, External_Name => "GetLastError";
   function Module_Handle (Name : System.Address) return System.Address
     with Import, Convention => C, External_Name => "GetModuleHandleW";
   function Load_Cursor (Instance, Name : System.Address) return System.Address
     with Import, Convention => C, External_Name => "LoadCursorW";
   function Create_Window
     (Extended_Style : C.unsigned; Class_Name, Text : System.Address;
      Style : C.unsigned; X, Y, Width, Height : C.int;
      Parent, Menu, Instance, Param : System.Address) return HWND
     with Import, Convention => C, External_Name => "CreateWindowExW";
   function Default_Procedure
     (Target : HWND; Message : C.unsigned; W_Param, L_Param : Word) return Word
     with Import, Convention => C, External_Name => "DefWindowProcW";
   function Destroy_Window (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "DestroyWindow";
   function Show_Window (Target : HWND; Command : C.int) return C.int
     with Import, Convention => C, External_Name => "ShowWindow";
   function Is_Window_Visible (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "IsWindowVisible";
   function Client_Rect (Target : HWND; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetClientRect";
   function Window_Rect (Target : HWND; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetWindowRect";
   function Is_Window_Enabled (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "IsWindowEnabled";
   function Enable_Window (Target : HWND; Enabled : C.int) return C.int
     with Import, Convention => C, External_Name => "EnableWindow";
   function System_Metric (Index : C.int) return C.int
     with Import, Convention => C, External_Name => "GetSystemMetrics";
   function Set_Window_Pos
     (Target, After : HWND; X, Y, Width, Height : C.int; Flags : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "SetWindowPos";
   function Move_Window
     (Target : HWND; X, Y, Width, Height, Repaint : C.int) return C.int
     with Import, Convention => C, External_Name => "MoveWindow";
   function Set_Window_Text (Target : HWND; Text : System.Address) return C.int
     with Import, Convention => C, External_Name => "SetWindowTextW";
   function Text_Length (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "GetWindowTextLengthW";
   function Read_Window_Text
     (Target : HWND; Buffer : System.Address; Capacity : C.int) return C.int
     with Import, Convention => C, External_Name => "GetWindowTextW";
   function Create_Brush (Color : C.unsigned) return System.Address
     with Import, Convention => C, External_Name => "CreateSolidBrush";
   function Delete_GDI_Object (Object : System.Address) return C.int
     with Import, Convention => C, External_Name => "DeleteObject";
   function System_Brush (Index : C.int) return System.Address
     with Import, Convention => C, External_Name => "GetSysColorBrush";
   function Paint_Rect (DC : System.Address; Area : access Rect; Brush : System.Address) return C.int
     with Import, Convention => C, External_Name => "FillRect";
   function Frame_Rect (DC : System.Address; Area : access Rect; Brush : System.Address) return C.int
     with Import, Convention => C, External_Name => "FrameRect";
   function Focus_Rect (DC : System.Address; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "DrawFocusRect";
   function Draw_Text (DC, Text : System.Address; Length : C.int; Area : access Rect;
                       Format : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "DrawTextW";
   function Save_DC (DC : System.Address) return C.int
     with Import, Convention => C, External_Name => "SaveDC";
   function Restore_DC (DC : System.Address; Saved : C.int) return C.int
     with Import, Convention => C, External_Name => "RestoreDC";
   function Select_GDI_Object (DC, Object : System.Address) return System.Address
     with Import, Convention => C, External_Name => "SelectObject";
   function System_Color (Index : C.int) return C.unsigned
     with Import, Convention => C, External_Name => "GetSysColor";
   function Redraw_Window (Target, Area, Region : System.Address; Flags : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "RedrawWindow";
   function Invalidate (Target, Area : System.Address; Erase : C.int) return C.int
     with Import, Convention => C, External_Name => "InvalidateRect";
   function Text_Color (DC : System.Address; Color : C.unsigned) return C.unsigned
     with Import, Convention => C, External_Name => "SetTextColor";
   function Background_Color (DC : System.Address; Color : C.unsigned) return C.unsigned
     with Import, Convention => C, External_Name => "SetBkColor";
   function Background_Mode (DC : System.Address; Mode : C.int) return C.int
     with Import, Convention => C, External_Name => "SetBkMode";
   function Create_Font
     (Height, Width, Escapement, Orientation, Weight : C.int;
      Italic, Underline, Strikeout, Charset, Out_Precision, Clip_Precision,
      Quality, Pitch_And_Family : C.unsigned; Face : System.Address) return System.Address
     with Import, Convention => C, External_Name => "CreateFontW";
   function Native_Message_Box (Owner, Text, Caption : System.Address; Flags : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "MessageBoxW";

   function Window_Style (Target : HWND; Index : C.int) return C.unsigned
     with Import, Convention => C, External_Name => "GetWindowLongW";
   function Change_Window_Style (Target : HWND; Index : C.int; Value : C.unsigned) return C.unsigned
     with Import, Convention => C, External_Name => "SetWindowLongW";

   function Send_Message
     (Target : HWND; Message : C.unsigned; W_Param, L_Param : Word) return Word
     with Import, Convention => C, External_Name => "SendMessageW";
   function Get_Message
     (Item : access Native_Message; Target : HWND;
      Minimum, Maximum : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "GetMessageW";
   function Translate_Message (Item : access Native_Message) return C.int
     with Import, Convention => C, External_Name => "TranslateMessage";
   function Dispatch_Message (Item : access Native_Message) return Word
     with Import, Convention => C, External_Name => "DispatchMessageW";

   WM_Size    : constant C.unsigned := 16#0005#;
   WM_Erasebkgnd : constant C.unsigned := 16#0014#;
   WM_Drawitem   : constant C.unsigned := 16#002B#;
   WM_Ctlcoloredit : constant C.unsigned := 16#0133#;
   WM_Ctlcolorstatic : constant C.unsigned := 16#0138#;
   WM_Close   : constant C.unsigned := 16#0010#;
   WM_Setredraw : constant C.unsigned := 16#000B#;
   WM_Setfont : constant C.unsigned := 16#0030#;
   RDW_Invalidate  : constant C.unsigned := 16#0001#;
   RDW_Erase       : constant C.unsigned := 16#0004#;
   RDW_Nochildren  : constant C.unsigned := 16#0040#;
   RDW_Allchildren : constant C.unsigned := 16#0080#;
   RDW_Frame       : constant C.unsigned := 16#0400#;
   WM_Command : constant C.unsigned := 16#0111#;
   WM_Notify  : constant C.unsigned := 16#004E#;
   WS_Child         : constant C.unsigned := 16#4000_0000#;
   WS_Visible       : constant C.unsigned := 16#1000_0000#;
   WS_Disabled      : constant C.unsigned := 16#0800_0000#;
   WS_Clipchildren  : constant C.unsigned := 16#0200_0000#;
   WS_Tabstop       : constant C.unsigned := 16#0001_0000#;
   WS_Overlapped    : constant C.unsigned := 16#00CF_0000#;
   WS_Ex_Clientedge : constant C.unsigned := 16#0000_0200#;
   ES_Autohscroll   : constant C.unsigned := 16#0080#;
   WS_Vscroll       : constant C.unsigned := 16#0020_0000#;
   BS_Autocheckbox  : constant C.unsigned := 3;
   BS_Ownerdraw     : constant C.unsigned := 11;
   BS_Typemask      : constant C.unsigned := 15;
   ODT_Button       : constant C.unsigned := 4;
   ODS_Selected     : constant C.unsigned := 16#0001#;
   ODS_Disabled     : constant C.unsigned := 16#0004#;
   ODS_Focus        : constant C.unsigned := 16#0010#;
   ODS_Nofocusrect   : constant C.unsigned := 16#0200#;
   DT_Center        : constant C.unsigned := 16#0001#;
   DT_Vcenter       : constant C.unsigned := 16#0004#;
   DT_Singleline    : constant C.unsigned := 16#0020#;
   DT_Noprefix      : constant C.unsigned := 16#0800#;
   DT_Endellipsis   : constant C.unsigned := 16#8000#;
   CBS_Dropdownlist : constant C.unsigned := 3;
   LVS_Report       : constant C.unsigned := 1;
   LVS_Singlesel    : constant C.unsigned := 4;
   LVS_Showselalways : constant C.unsigned := 8;
   LVS_EX_Fullrowselect : constant Word := 16#0020#;
   LVS_EX_Doublebuffer  : constant Word := 16#0001_0000#;
   BM_Getcheck : constant C.unsigned := 16#00F0#;
   BM_Setcheck : constant C.unsigned := 16#00F1#;
   BM_Setstyle : constant C.unsigned := 16#00F4#;
   CB_Addstring : constant C.unsigned := 16#0143#;
   CB_Getcount : constant C.unsigned := 16#0146#;
   CB_Getcursel : constant C.unsigned := 16#0147#;
   CB_Resetcontent : constant C.unsigned := 16#014B#;
   CB_Setcursel : constant C.unsigned := 16#014E#;
   CB_Showdropdown : constant C.unsigned := 16#014F#;
   CB_Getitemheight : constant C.unsigned := 16#0154#;
   Max_Selector_Rows : constant Word := 10;
   SM_Cyborder : constant C.int := 6;
   SWP_Nomove : constant C.unsigned := 16#0002#;
   SWP_Nozorder : constant C.unsigned := 16#0004#;
   SWP_Noactivate : constant C.unsigned := 16#0010#;
   CBN_Selchange : constant Word := 1;
   LVM_First : constant C.unsigned := 16#1000#;
   LVM_Setbkcolor : constant C.unsigned := LVM_First + 1;
   LVM_Getitemcount : constant C.unsigned := LVM_First + 4;
   LVM_Deleteitem : constant C.unsigned := LVM_First + 8;
   LVM_Deleteallitems : constant C.unsigned := LVM_First + 9;
   LVM_Getnextitem : constant C.unsigned := LVM_First + 12;
   LVM_Setcolumnwidth : constant C.unsigned := LVM_First + 30;
   LVM_Getheader : constant C.unsigned := LVM_First + 31;
   LVM_Settextcolor : constant C.unsigned := LVM_First + 36;
   LVM_Settextbkcolor : constant C.unsigned := LVM_First + 38;
   LVM_Setitemstate : constant C.unsigned := LVM_First + 43;
   LVM_Setextendedstyle : constant C.unsigned := LVM_First + 54;
   LVM_Insertitem : constant C.unsigned := LVM_First + 77;
   LVM_Insertcolumn : constant C.unsigned := LVM_First + 97;
   LVM_Getitemtext : constant C.unsigned := LVM_First + 115;
   LVM_Setitemtext : constant C.unsigned := LVM_First + 116;
   HDM_Getitemcount : constant C.unsigned := 16#1200#;
   LVIF_Text : constant C.unsigned := 1;
   LVIF_State : constant C.unsigned := 8;
   LVIS_Focused : constant C.unsigned := 1;
   LVIS_Selected : constant C.unsigned := 2;
   LVNI_Selected : constant Word := 2;
   LVCF_Width : constant C.unsigned := 2;
   LVCF_Text : constant C.unsigned := 4;
   LVN_Itemchanged : constant C.unsigned := 16#FFFF_FF9B#; -- -101
   LVN_Itemactivate : constant C.unsigned := 16#FFFF_FF8E#; -- -114
   MF_Popup : constant C.unsigned := 16#0010#;
   MF_Separator : constant C.unsigned := 16#0800#;
   MF_Byposition : constant C.unsigned := 16#0400#;
   -- CB_ERR and list-view failure indices are negative native values.
   No_Index : constant Word := Word'Last;
   BN_Clicked : constant Word := 0;
   EN_Change  : constant Word := 16#0300#;
   SW_Hide : constant C.int := 0;
   SW_Show : constant C.int := 5;
   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Instance : System.Address := System.Null_Address;
   Registered : Boolean := False;

   type Node is record
      Handle : Handle_Type;
      Parent : Handle_Type;
      Kind : Kind_Type;
      Native : HWND := System.Null_Address;
      Event, Activation : Event_Id := No_Event;
      Menu_Command : Word := 0;
      Orientation : Layout.Layout_Type := Layout.Vertical;
      Padding, Spacing : Natural := 4;
      Expand : Boolean := True;
      Columns : Positive := 1;
      Min_Width, Min_Height : Natural := 0;
      Brush, Font : System.Address := System.Null_Address;
      Background, Foreground : C.unsigned := 0;
      Has_Foreground : Boolean := False;
      Owner_Draw, Left_Aligned : Boolean := False;
      Update_Depth : Natural := 0; -- Only used by already shown frames.
      Font_Size : Positive := 10;
      Font_Weight : Styles.Font_Weight_Type := Styles.Normal;
   end record;
   package Node_Vectors is new Ada.Containers.Vectors (Positive, Node);
   package Event_Vectors is new Ada.Containers.Vectors (Positive, Event_Id);
   Nodes : Node_Vectors.Vector;
   Events : Event_Vectors.Vector;
   Next_Handle : Handle_Type := No_Handle;
   Next_Menu_Command : Word := 0;
   Running : Boolean := False;
   Silent : Boolean := False;
   Failed : Boolean := False;
   Pending : Ada.Exceptions.Exception_Occurrence;

   function Find (Handle : Handle_Type) return Natural is
   begin
      for I in 1 .. Natural (Nodes.Length) loop
         if Nodes (I).Handle = Handle then return I; end if;
      end loop;
      return 0;
   end Find;

   function Find_Native (Target : HWND) return Natural is
   begin
      if Target /= System.Null_Address then
         for I in 1 .. Natural (Nodes.Length) loop
            if Nodes (I).Kind not in Menu_Bar | Menu | Menu_Item
              and then Nodes (I).Native = Target then return I; end if;
         end loop;
      end if;
      return 0;
   end Find_Native;

   function Get_Node (Handle : Handle_Type) return Node is
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise GUI_Error with "Invalid Win32 handle"; end if;
      return Nodes (I);
   end Get_Node;

   -- Resolve the closest painted ancestor without sharing ownership of GDI
   -- brushes. This makes unstyled containers (including layout spacers)
   -- inherit the actual parent background.
   function Background_Index (Index : Natural) return Natural is
      I : Natural := Index;
   begin
      while I /= 0 loop
         if Nodes (I).Brush /= System.Null_Address then return I; end if;
         I := Find (Nodes (I).Parent);
      end loop;
      return 0;
   end Background_Index;

   function Window_Index (Handle : Handle_Type) return Natural is
      I : Natural := Find (Handle);
   begin
      while I /= 0 loop
         if Nodes (I).Kind = Window then return I; end if;
         I := Find (Nodes (I).Parent);
      end loop;
      return 0;
   end Window_Index;

   function Is_Updating (Handle : Handle_Type) return Boolean is
      Owner : constant Natural := Window_Index (Handle);
   begin
      return Owner /= 0 and then Nodes (Owner).Update_Depth /= 0;
   end Is_Updating;

   function Menu_Window (Handle : Handle_Type) return HWND is
      Current : Node := Get_Node (Handle);
   begin
      while Current.Kind /= Window loop
         if Current.Parent = No_Handle then return System.Null_Address; end if;
         Current := Get_Node (Current.Parent);
      end loop;
      return Current.Native;
   end Menu_Window;

   procedure Redraw_Menu (Handle : Handle_Type) is
      Target : constant HWND := Menu_Window (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Target /= System.Null_Address then Ignored := Native_Draw_Menu (Target); end if;
   end Redraw_Menu;

   function Native_Count (Value : Word) return Natural is
   begin
      if Value > Word (Natural'Last) then
         raise GUI_Error with "Win32 control count failed";
      end if;
      return Natural (Value);
   end Native_Count;

   procedure Check_Callback is
   begin
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   end Check_Callback;

   -- All native mutations use the same event-suppression boundary.
   function Silent_Message (Target : HWND; Message : C.unsigned;
                            W_Param, L_Param : Word) return Word is
      Previous : constant Boolean := Silent;
      Result : Word;
   begin
      Silent := True;
      Result := Send_Message (Target, Message, W_Param, L_Param);
      Silent := Previous;
      Check_Callback;
      return Result;
   exception
      when others =>
         Silent := Previous;
         raise;
   end Silent_Message;

   -- For CBS_DROPDOWNLIST the native window size includes the popup,
   -- even though GetWindowRect reports only the closed selection field.
   -- Keep at most ten complete rows and let Windows supply the scrollbar.
   function Selector_Height (Target : HWND; Closed_Height : C.int) return C.int is
      Count : constant Word := Send_Message (Target, CB_Getcount, 0, 0);
      Row_Height : constant Word := Send_Message (Target, CB_Getitemheight, 0, 0);
      Rows : constant Word := Word'Max (1, Word'Min (Count, Max_Selector_Rows));
   begin
      if Count = No_Index or else Row_Height = 0 or else Row_Height > Word (C.int'Last / 10 - 1) then
         return Closed_Height;
      end if;
      return Closed_Height + C.int (Rows * Row_Height) + 2 * System_Metric (SM_Cyborder);
   end Selector_Height;

   function Selector_Height (Target : HWND) return C.int is
      Area : aliased Rect;
   begin
      if Window_Rect (Target, Area'Access) = 0 then return 30; end if;
      return Selector_Height (Target, C.int (Area.Bottom - Area.Top));
   end Selector_Height;

   -- Refresh after count or font changes, including while a page is hidden.
   -- Do not turn a successful list mutation into a failed Add_Item merely
   -- because the native presentation update could not be applied.
   procedure Refresh_Selector (Target : HWND) is
      Previous : constant Boolean := Silent;
      Empty : constant Boolean := Send_Message (Target, CB_Getcount, 0, 0) = 0;
      Area : aliased Rect;
      Ignored : C.int;
      Ignored_Message : Word;
      pragma Unreferenced (Ignored, Ignored_Message);
   begin
      Silent := True;
      if Empty and then Is_Window_Enabled (Target) /= 0 then
         Ignored_Message := Send_Message (Target, CB_Showdropdown, 0, 0);
         Ignored := Enable_Window (Target, 0);
      elsif not Empty and then Is_Window_Enabled (Target) = 0 then
         Ignored := Enable_Window (Target, 1);
      end if;
      if Window_Rect (Target, Area'Access) /= 0 then
         Ignored := Set_Window_Pos (Target, System.Null_Address, 0, 0,
            C.int (Area.Right - Area.Left),
            Selector_Height (Target, C.int (Area.Bottom - Area.Top)),
            SWP_Nomove or SWP_Nozorder or SWP_Noactivate);
      end if;
      Silent := Previous;
   exception
      when others =>
         Silent := Previous;
         raise;
   end Refresh_Selector;

   function Layout_Child (Item : Node; Parent : Handle_Type) return Boolean is
     (Item.Parent = Parent and then Item.Kind not in Menu_Bar | Menu | Menu_Item);

   -- Invalidate the content once, asynchronously. Repaint child control
   -- borders as well, but do not invalidate the frame's native menu/title bar.
   procedure Redraw_Contents (Handle : Handle_Type) is
      P : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Redraw_Window (P.Native, System.Null_Address, System.Null_Address,
                               RDW_Invalidate or RDW_Erase or RDW_Nochildren);
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            Ignored := Redraw_Window (Child.Native, System.Null_Address, System.Null_Address,
               RDW_Invalidate or RDW_Erase or RDW_Frame or RDW_Allchildren);
         end if;
      end loop;
   end Redraw_Contents;

   -- WM_SETREDRAW(FALSE) on a shown top-level window temporarily removes
   -- WS_VISIBLE but retains its pixels. Never resume a window we did not lock
   -- (TRUE would show a hidden window). No application handler is dispatched.
   procedure Resume_Update (Handle : Handle_Type; Repaint : Boolean) is
      I : constant Natural := Find (Handle);
      Target : HWND;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if I = 0 or else Nodes (I).Update_Depth = 0 then return; end if;
      Target := Nodes (I).Native;
      Ignored := Send_Message (Target, WM_Setredraw, 1, 0);
      Nodes (I).Update_Depth := 0;
      if Repaint then Redraw_Contents (Handle); end if;
   end Resume_Update;

   function Flexible (Item : Node) return Boolean is
     ((Item.Kind = Panel and then Item.Expand) or else Item.Kind = Table);

   -- At this stage the layout uses simple logical-pixel measurements.
   -- Non-expanding panels derive their size from their actual content.
   function Preferred (Item : Node; Vertical : Boolean) return Natural is
      Count, Sum, Maximum, Value : Natural := 0;
      Pixels : constant Natural := (Item.Font_Size * 4 + 2) / 3;
      Caption_Width : Natural := 0;
      Minimum : constant Natural := (if Vertical then Item.Min_Height else Item.Min_Width);
   begin
      if Item.Kind in Panel | Window then
         for Child of Nodes loop
            if Layout_Child (Child, Item.Handle) then
               Count := Count + 1;
               Value := Preferred (Child, Vertical);
               Sum := Sum + Value;
               Maximum := Natural'Max (Maximum, Value);
            end if;
         end loop;
         if Item.Orientation = Layout.Grid then
            Count := (if Vertical then (Count + Item.Columns - 1) / Item.Columns
                      else Natural'Min (Count, Item.Columns));
            Value := Count * Maximum + (if Count = 0 then 0 else Count - 1) * Item.Spacing;
         elsif Vertical = (Item.Orientation = Layout.Vertical) then
            Value := Sum + (if Count = 0 then 0 else Count - 1) * Item.Spacing;
         else
            Value := Maximum;
         end if;
         Value := Value + 2 * Item.Padding;
      else
         if not Vertical and then Item.Kind in Label | Button | Checkbox then
            Caption_Width := Natural (Text_Length (Item.Native)) * Natural'Max (7, Pixels * 3 / 5);
         end if;
         case Item.Kind is
            when Label =>
               Value := (if Vertical then Natural'Max (20, Pixels + 8) else Caption_Width + 8);
            when Text_Entry | Selector =>
               Value := (if Vertical then Natural'Max (30, Pixels + 12) else 150);
            when Button | Checkbox =>
               Value := (if Vertical then Natural'Max (32, Pixels + 12)
                         else Natural'Max (80, Caption_Width + 24));
            when Table => Value := 160;
            when others => Value := 0;
         end case;
      end if;
      return Natural'Max (Minimum, Value);
   end Preferred;

   procedure Arrange (Handle : Handle_Type) is
      P : constant Node := Get_Node (Handle);
      Area : aliased Rect;
      Count, Flex_Count, Fixed, Remaining, Position : Integer := 0;
      W, H, Size, Available, Rows, Index, Cell_W, Cell_H : Integer;
      Vertical : constant Boolean := P.Orientation = Layout.Vertical;

      procedure Place (Child : Node; X, Y, Width, Height : Integer) is
      begin
         -- MoveWindow(..., TRUE) calls UpdateWindow synchronously for each
         -- widget. Move without painting; the outer operation invalidates once.
         if Move_Window (Child.Native, C.int (X), C.int (Y), C.int (Width),
            (if Child.Kind = Selector then Selector_Height (Child.Native) else C.int (Height)), 0) = 0
         then
            raise GUI_Error with "MoveWindow failed:" & C.unsigned'Image (Last_Error);
         end if;
         if Child.Kind = Panel then Arrange (Child.Handle); end if;
      end Place;
   begin
      if P.Kind not in Window | Panel then return; end if;
      if Client_Rect (P.Native, Area'Access) = 0 then raise GUI_Error with "GetClientRect failed"; end if;
      W := Integer'Max (0, Integer (Area.Right - Area.Left) - 2 * P.Padding);
      H := Integer'Max (0, Integer (Area.Bottom - Area.Top) - 2 * P.Padding);
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            Count := Count + 1;
            if Flexible (Child) then
               Flex_Count := Flex_Count + 1;
            else
               Fixed := Fixed + Preferred (Child, Vertical);
            end if;
         end if;
      end loop;
      if Count = 0 then return; end if;
      if P.Orientation = Layout.Grid then
         Rows := (Count + P.Columns - 1) / P.Columns;
         Cell_W := Integer'Max (0, W - (P.Columns - 1) * P.Spacing) / P.Columns;
         Cell_H := Integer'Max (0, H - (Rows - 1) * P.Spacing) / Rows;
         Index := 0;
         for Child of Nodes loop
            if Layout_Child (Child, Handle) then
               Place (Child, P.Padding + (Index mod P.Columns) * (Cell_W + P.Spacing),
                      P.Padding + (Index / P.Columns) * (Cell_H + P.Spacing), Cell_W, Cell_H);
               Index := Index + 1;
            end if;
         end loop;
         return;
      end if;
      Available := (if Vertical then H else W);
      Remaining := Integer'Max (0, Available - Fixed - (Count - 1) * P.Spacing);
      Position := P.Padding;
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            if Flexible (Child) then
               Size := Remaining / Flex_Count;
               Remaining := Remaining - Size;
               Flex_Count := Flex_Count - 1;
            else
               Size := Preferred (Child, Vertical);
            end if;
            if Vertical then
               Place (Child, P.Padding, Position, W, Size);
            else
               Place (Child, Position, P.Padding, Size, H);
            end if;
            Position := Position + Size + P.Spacing;
         end if;
      end loop;
   end Arrange;

   -- BUTTON still owns hit testing, capture, focus and BN_CLICKED. Only its
   -- paint request is handled here when the caller supplied custom colours.
   procedure Paint_Button (Item : Node; Request : Draw_Item) is
      DC : constant System.Address := Request.DC;
      Area : aliased Rect := Request.Area;
      Text_Area : aliased Rect := Request.Area;
      Brush : constant System.Address :=
        (if Item.Brush = System.Null_Address then System_Brush (15) else Item.Brush);
      Pressed : constant Boolean := (Request.State and ODS_Selected) /= 0;
      Color : constant C.unsigned :=
        (if (Request.State and ODS_Disabled) /= 0 then System_Color (17)
         elsif Item.Has_Foreground then Item.Foreground else System_Color (18));
      Buffer : aliased C.wchar_array (0 .. C.size_t (Text_Length (Item.Native))) :=
        (others => C.wide_nul);
      Format : constant C.unsigned := DT_Vcenter or DT_Singleline or DT_Noprefix or DT_Endellipsis
        or (if Item.Left_Aligned then 0 else DT_Center);
      Saved : constant C.int := Save_DC (DC);
      Ignored : C.int;
      Ignored_Color : C.unsigned;
      Ignored_Object : System.Address;
      pragma Unreferenced (Ignored, Ignored_Color, Ignored_Object);
   begin
      if Saved = 0 then return; end if;
      Ignored := Paint_Rect (DC, Area'Access, Brush);
      if Item.Brush = System.Null_Address or else Pressed then
         Ignored := Frame_Rect (DC, Area'Access, System_Brush (16));
      end if;
      if Item.Font /= System.Null_Address then
         Ignored_Object := Select_GDI_Object (DC, Item.Font);
      end if;
      Ignored_Color := Text_Color (DC, Color);
      Ignored := Background_Mode (DC, 1); -- TRANSPARENT
      Ignored := Read_Window_Text (Item.Native, Buffer'Address, C.int (Buffer'Length));
      Text_Area.Left := Text_Area.Left + (if Item.Left_Aligned then 12 else 4);
      Text_Area.Right := C.long'Max (Text_Area.Left, Text_Area.Right - 4);
      if Pressed then
         Text_Area.Left := Text_Area.Left + 1;
         Text_Area.Top := Text_Area.Top + 1;
      end if;
      Ignored := Draw_Text (DC, Buffer'Address, -1, Text_Area'Access, Format);
      if (Request.State and ODS_Focus) /= 0 and then (Request.State and ODS_Nofocusrect) = 0
        and then Area.Right - Area.Left > 6 and then Area.Bottom - Area.Top > 6
      then
         Area.Left := Area.Left + 3;
         Area.Top := Area.Top + 3;
         Area.Right := Area.Right - 3;
         Area.Bottom := Area.Bottom - 3;
         Ignored := Focus_Rect (DC, Area'Access);
      end if;
      Ignored := Restore_DC (DC, Saved);
   exception
      when others =>
         if Saved /= 0 then Ignored := Restore_DC (DC, Saved); end if;
         raise;
   end Paint_Button;

   function Window_Proc
     (Target : HWND; Message : C.unsigned; W_Param, L_Param : Word)
      return Word with Convention => C;

   function Window_Proc
     (Target : HWND; Message : C.unsigned; W_Param, L_Param : Word)
      return Word is
      I : Natural;
      Notification : Word;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      case Message is
         when WM_Size =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind = Window and then Nodes (I).Update_Depth = 0 then
               Arrange (Nodes (I).Handle);
               Redraw_Contents (Nodes (I).Handle);
            end if;
         when WM_Erasebkgnd =>
            I := Background_Index (Find_Native (Target));
            if I /= 0 then
               declare
                  Area : aliased Rect;
               begin
                  if Client_Rect (Target, Area'Access) /= 0 then
                     if Paint_Rect (SSE.To_Address (W_Param), Area'Access, Nodes (I).Brush) /= 0 then
                        return 1;
                     end if;
                  end if;
               end;
            end if;
         when WM_Drawitem =>
            if L_Param /= 0 then
               declare
                  Request : constant Draw_Item := Draw_Access.To_Pointer (SSE.To_Address (L_Param)).all;
               begin
                  if Request.Control_Kind = ODT_Button then
                     I := Find_Native (Request.Target);
                     if I /= 0 and then Nodes (I).Kind = Button and then Nodes (I).Owner_Draw then
                        Paint_Button (Nodes (I), Request);
                        return 1;
                     end if;
                  end if;
               end;
            end if;
         when WM_Ctlcolorstatic | WM_Ctlcoloredit =>
            I := Find_Native (SSE.To_Address (L_Param));
            if I /= 0 then
               declare
                  Child : constant Node := Nodes (I);
                  Parent_Index : constant Natural := Background_Index (Find_Native (Target));
                  DC : constant System.Address := SSE.To_Address (W_Param);
                  Brush : System.Address := Child.Brush;
                  Color : C.unsigned := Child.Background;
                  Ignored_Color : C.unsigned;
                  pragma Unreferenced (Ignored_Color);
               begin
                  if Message = WM_Ctlcolorstatic and then Brush = System.Null_Address
                    and then Parent_Index /= 0
                  then
                     Brush := Nodes (Parent_Index).Brush;
                     Color := Nodes (Parent_Index).Background;
                  end if;
                  if Child.Has_Foreground or else Brush /= System.Null_Address then
                     if Child.Has_Foreground then
                        Ignored_Color := Text_Color (DC, Child.Foreground);
                     end if;
                     if Brush /= System.Null_Address then
                        Ignored_Color := Background_Color (DC, Color);
                     else
                        Brush := System_Brush (5); -- COLOR_WINDOW (not owned)
                     end if;
                     if Message = WM_Ctlcolorstatic then
                        Ignored := Background_Mode (DC, 1); -- TRANSPARENT
                     end if;
                     return SSE.To_Integer (Brush);
                  end if;
               end;
            end if;
         when WM_Command =>
            -- Capture the core event identity before leaving the native
            -- callback. Application code is dispatched later by Run.
            if Running and then not Silent then
               Notification := (W_Param / 16#1_0000#) and 16#FFFF#;
               if L_Param = 0 and then Notification = 0 then
                  -- Menu command IDs are never reused; scope them to this frame.
                  for Item of Nodes loop
                     if Item.Kind = Menu_Item and then Item.Menu_Command = (W_Param and 16#FFFF#)
                       and then Item.Activation /= No_Event
                       and then Menu_Window (Item.Parent) = Target
                     then
                        Events.Append (Item.Activation);
                        exit;
                     end if;
                  end loop;
               else
                  I := Find_Native (SSE.To_Address (L_Param));
                  if I /= 0 and then Nodes (I).Event /= No_Event
                    and then ((Nodes (I).Kind in Button | Checkbox and then Notification = BN_Clicked)
                      or else (Nodes (I).Kind = Text_Entry and then Notification = EN_Change)
                      or else (Nodes (I).Kind = Selector and then Notification = CBN_Selchange))
                  then
                     Events.Append (Nodes (I).Event);
                  end if;
               end if;
            end if;
            return 0;
         when WM_Notify =>
            if Running and then not Silent and then L_Param /= 0 then
               declare
                  Header : constant Notify_Header :=
                    Header_Access.To_Pointer (SSE.To_Address (L_Param)).all;
               begin
                  I := Find_Native (Header.Source);
                  if I /= 0 and then Nodes (I).Kind = Table then
                     if Header.Code = LVN_Itemchanged then
                        declare
                           Change : constant List_Notification :=
                             List_Access.To_Pointer (SSE.To_Address (L_Param)).all;
                           E : constant Event_Id := Nodes (I).Event;
                        begin
                           if (Change.Changed and LVIF_State) /= 0
                             and then ((Change.New_State xor Change.Old_State) and LVIS_Selected) /= 0
                             and then E /= No_Event and then not Events.Contains (E)
                           then
                              Events.Append (E);
                           end if;
                        end;
                     elsif Header.Code = LVN_Itemactivate then
                        if Nodes (I).Activation /= No_Event
                          and then Send_Message (Header.Source, LVM_Getnextitem, No_Index, LVNI_Selected) /= No_Index
                        then
                           Events.Append (Nodes (I).Activation);
                        end if;
                     end if;
                  end if;
               end;
            end if;
            return 0;
         when WM_Close =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind = Window then
               -- Core owns native destruction; closing only hides the frame.
               -- Cancel an outstanding redraw batch before hiding, so a later
               -- End_Update cannot inadvertently restore WS_VISIBLE.
               Resume_Update (Nodes (I).Handle, Repaint => False);
               Ignored := Show_Window (Target, SW_Hide);
               return 0;
            end if;
         when others => null;
      end case;
      return Default_Procedure (Target, Message, W_Param, L_Param);
   exception
      when E : others =>
         Failed := True;
         Ada.Exceptions.Save_Occurrence (Pending, E);
         return 0;
   end Window_Proc;

   procedure Ensure_Class is
      Item : aliased Window_Class;
      Controls : aliased Common_Controls := (Size => 8, Classes => 1); -- ICC_LISTVIEW_CLASSES
   begin
      if Registered then return; end if;
      if Init_Controls (Controls'Access) = 0 then raise GUI_Error with "InitCommonControlsEx failed"; end if;
      Instance := Module_Handle (System.Null_Address);
      if Instance = System.Null_Address then
         raise GUI_Error with "Cannot get Windows module handle";
      end if;
      Item := (Style => 0, Proc => Window_Proc'Access,
               Class_Extra => 0, Window_Extra => 0, Instance => Instance,
               Icon => System.Null_Address,
               Cursor => Load_Cursor (System.Null_Address, SSE.To_Address (32512)),
               Background => SSE.To_Address (6), -- COLOR_WINDOW + 1
               Menu_Name => System.Null_Address, Class_Name => Class_Name'Address);
      if Register_Class (Item'Access) = 0 then
         raise GUI_Error with "RegisterClassW failed:" & C.unsigned'Image (Last_Error);
      end if;
      Registered := True;
   end Ensure_Class;

   function Any_Visible_Window return Boolean is
   begin
      for Item of Nodes loop
         if Item.Kind = Window
           and then (Item.Update_Depth /= 0 or else Is_Window_Visible (Item.Native) /= 0)
         then
            return True;
         end if;
      end loop;
      return False;
   end Any_Visible_Window;

   -- HMENU objects do not participate in the HWND layout tree. The core
   -- destroys descendants first; separators are owned by their native menu.
   function Create_Menu_Node (Kind : Kind_Type; Parent : Handle_Type;
                              Text : String; Activation : Event_Id)
      return Handle_Type is
      P : constant Node := Get_Node (Parent);
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Native : System.Address := System.Null_Address;
      Command : Word := 0;
      Position : C.int := 0;
      Attached : Boolean := False;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      Nodes.Reserve_Capacity (Nodes.Length + 1);
      case Kind is
         when Menu_Bar =>
            Native := Native_Create_Menu;
            if Native = System.Null_Address then raise GUI_Error with "CreateMenu failed"; end if;
            Attached := Native_Set_Menu (P.Native, Native) /= 0;
         when Menu =>
            Position := Native_Menu_Count (P.Native);
            if Position < 0 then raise GUI_Error with "GetMenuItemCount failed"; end if;
            Native := Native_Create_Popup;
            if Native = System.Null_Address then raise GUI_Error with "CreatePopupMenu failed"; end if;
            Attached := Native_Append_Menu (P.Native, MF_Popup, SSE.To_Integer (Native), Buffer'Address) /= 0;
         when Menu_Item =>
            if Next_Menu_Command = 65_534 then raise GUI_Error with "Win32 menu command IDs exhausted"; end if;
            Next_Menu_Command := Next_Menu_Command + 1;
            Command := Next_Menu_Command;
            Attached := Native_Append_Menu (P.Native, 0, Command, Buffer'Address) /= 0;
         when others => raise GUI_Error;
      end case;
      if not Attached then raise GUI_Error with "Win32 menu attachment failed"; end if;
      Redraw_Menu (Parent);
      Check_Callback;
      Next_Handle := Next_Handle + 1;
      Nodes.Append (Node'(Handle => Next_Handle, Parent => Parent, Kind => Kind,
                          Native => Native, Activation => Activation, Menu_Command => Command,
                          others => <>));
      return Next_Handle;
   exception
      when others =>
         if Attached then
            case Kind is
               when Menu_Bar =>
                  Ignored := Native_Set_Menu (P.Native, System.Null_Address);
                  Ignored := Native_Destroy_Menu (Native);
               when Menu =>
                  Ignored := Native_Delete_Menu (P.Native, C.unsigned (Position), MF_Byposition);
               when Menu_Item =>
                  Ignored := Native_Delete_Menu (P.Native, C.unsigned (Command), 0);
               when others => null;
            end case;
            Redraw_Menu (Parent);
         elsif Native /= System.Null_Address then
            Ignored := Native_Destroy_Menu (Native);
         end if;
         raise;
   end Create_Menu_Node;

   procedure Destroy_Menu_Node (Item : Node) is
      P : constant Node := Get_Node (Item.Parent);
      Count, Ignored : C.int;
      Removed : Boolean := False;
      pragma Unreferenced (Ignored);
   begin
      case Item.Kind is
         when Menu_Bar =>
            if Native_Set_Menu (P.Native, System.Null_Address) = 0 then
               raise GUI_Error with "SetMenu failed";
            end if;
            if Native_Destroy_Menu (Item.Native) = 0 then
               Ignored := Native_Set_Menu (P.Native, Item.Native);
               raise GUI_Error with "DestroyMenu failed";
            end if;
         when Menu =>
            Count := Native_Menu_Count (P.Native);
            if Count < 0 then raise GUI_Error with "GetMenuItemCount failed"; end if;
            for Position in 0 .. Count - 1 loop
               if Native_Submenu (P.Native, Position) = Item.Native then
                  Removed := Native_Delete_Menu (P.Native, C.unsigned (Position), MF_Byposition) /= 0;
                  exit;
               end if;
            end loop;
            if not Removed then raise GUI_Error with "DeleteMenu submenu failed"; end if;
         when Menu_Item =>
            if Native_Delete_Menu (P.Native, C.unsigned (Item.Menu_Command), 0) = 0 then
               raise GUI_Error with "DeleteMenu item failed";
            end if;
         when others => raise GUI_Error;
      end case;
      Redraw_Menu (Item.Parent);
   end Destroy_Menu_Node;

   function New_Font (Size : Positive; Weight : Styles.Font_Weight_Type) return System.Address is
      Face : aliased constant C.wchar_array := C.To_C (Wide_String'("Segoe UI"));
      Font : constant System.Address :=
        Create_Font (-C.int ((Size * 4 + 2) / 3), 0, 0, 0,
                     (if Weight = Styles.Bold then 700 else 400),
                     0, 0, 0, 1, 0, 0, 0, 0, Face'Address);
   begin
      if Font = System.Null_Address then raise GUI_Error with "CreateFontW failed"; end if;
      return Font;
   end New_Font;

   procedure Set_Control_Font (Target : HWND; Kind : Kind_Type; Font : System.Address;
                               Repaint : Boolean := True) is
      Header : HWND;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Send_Message (Target, WM_Setfont, SSE.To_Integer (Font), (if Repaint then 1 else 0));
      if Kind = Table then
         Header := SSE.To_Address (Send_Message (Target, LVM_Getheader, 0, 0));
         if Header /= System.Null_Address then
            Ignored := Send_Message (Header, WM_Setfont, SSE.To_Integer (Font), (if Repaint then 1 else 0));
         end if;
      elsif Kind = Selector then
         Refresh_Selector (Target);
      end if;
   end Set_Control_Font;

   type Win32_Driver is new Driver_Type with null record;
   overriding function Create (Driver : in out Win32_Driver; Kind : Kind_Type;
                    Parent : Handle_Type; Text : String;
                    Width, Height : Natural; Event, Activate_Event : Event_Id;
                    Expand : Boolean := True) return Handle_Type;
   overriding procedure Destroy (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Show (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Run (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Begin_Update (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure End_Update (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Set_Layout (Driver : in out Win32_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural);
   overriding procedure Set_Background (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Foreground (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Left_Aligned (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Set_Minimum_Size (Driver : in out Win32_Driver; Handle : Handle_Type;
                                          Width, Height : Natural);
   overriding procedure Set_Font_Size (Driver : in out Win32_Driver; Handle : Handle_Type; Size : Positive);
   overriding procedure Set_Font_Weight (Driver : in out Win32_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type);
   overriding procedure Set_Text (Driver : in out Win32_Driver; Handle : Handle_Type;
                       Text : String);
   overriding function Get_Text (Driver : in out Win32_Driver; Handle : Handle_Type) return String;
   overriding procedure Set_Checked (Driver : in out Win32_Driver; Handle : Handle_Type; Checked : Boolean);
   overriding function Is_Checked (Driver : in out Win32_Driver; Handle : Handle_Type) return Boolean;
   overriding procedure Add_Item (Driver : in out Win32_Driver; Handle : Handle_Type; Text : String);
   overriding procedure Clear_Items (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Set_Selected (Driver : in out Win32_Driver; Handle : Handle_Type; Index : Natural);
   overriding function Get_Selected (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Table_Add_Column (Driver : in out Win32_Driver; Handle : Handle_Type; Title : String; Width : Positive);
   overriding procedure Table_Set_Column_Width (Driver : in out Win32_Driver; Handle : Handle_Type; Column, Width : Positive);
   overriding procedure Table_Add_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array);
   overriding procedure Table_Remove_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Positive);
   overriding procedure Table_Set_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String);
   overriding function Table_Get_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive) return String;
   overriding procedure Table_Clear (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding function Table_Row_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural;
   overriding function Table_Column_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Table_Select_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Natural);
   overriding function Table_Selected_Row (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Menu_Add_Separator (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding function Message_Dialog (Driver : in out Win32_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type;
   overriding function File_Dialog (Driver : in out Win32_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String;
   overriding procedure Dialog_Add_Button (Driver : in out Win32_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type);
   overriding function Show_Modal (Driver : in out Win32_Driver; Handle : Handle_Type) return Dialogs.Dialog_Result_Type;
   overriding procedure End_Modal (Driver : in out Win32_Driver; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type);

   overriding function Create (Driver : in out Win32_Driver; Kind : Kind_Type;
                    Parent : Handle_Type; Text : String;
                    Width, Height : Natural; Event, Activate_Event : Event_Id;
                    Expand : Boolean := True) return Handle_Type is
      pragma Unreferenced (Driver);
      Native : HWND := System.Null_Address;
      Font : System.Address := System.Null_Address;
      Parent_Window : HWND := System.Null_Address;
      Text_Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Class_Buffer : aliased constant C.wchar_array := C.To_C
        (Wide_String'(case Kind is
           when Button | Checkbox => "BUTTON", when Label => "STATIC",
           when Text_Entry => "EDIT", when Selector => "COMBOBOX",
           when Table => "SysListView32", when others => "NAT.Win32"));
      Style : C.unsigned := WS_Child or WS_Visible;
      Extended_Style : C.unsigned := 0;
      X, Y : C.int := 0;
      W, H : C.int := 100;
      Ignored : Word;
      Cleanup : C.int;
      pragma Unreferenced (Ignored, Cleanup);
      Previous_Silent : constant Boolean := Silent;
      Id : Handle_Type;
      P : Node;
   begin
      if Next_Handle = Handle_Type'Last then raise GUI_Error with "Win32 handle exhausted"; end if;
      if Kind in Menu_Bar | Menu | Menu_Item then
         return Create_Menu_Node (Kind, Parent, Text, Activate_Event);
      end if;
      Nodes.Reserve_Capacity (Nodes.Length + 1);
      if Kind = Application then
         Ensure_Class;
         Events.Clear;
         Failed := False;
      else
         P := Get_Node (Parent);
         if Kind = Window then
            Style := WS_Overlapped or WS_Clipchildren;
            X := C.int'First; Y := C.int'First;
            W := C.int (Width); H := C.int (Height);
         elsif Kind in Panel | Label | Button | Text_Entry | Checkbox | Selector | Table then
            Parent_Window := P.Native;
            case Kind is
               when Panel => Style := Style or WS_Clipchildren;
               when Button => Style := Style or WS_Tabstop;
               when Checkbox => Style := Style or WS_Tabstop or BS_Autocheckbox;
               when Selector =>
                  Style := Style or WS_Tabstop or WS_Vscroll or CBS_Dropdownlist or WS_Disabled;
                  H := 30;
               when Table =>
                  Style := Style or WS_Tabstop or LVS_Report or LVS_Singlesel or LVS_Showselalways;
                  Extended_Style := WS_Ex_Clientedge;
               when Text_Entry =>
                  Style := Style or WS_Tabstop or ES_Autohscroll;
                  Extended_Style := WS_Ex_Clientedge;
               when others => null;
            end case;
         else
            raise GUI_Error with "Win32 preview: widget not implemented";
         end if;
         Silent := True;
         Native := Create_Window (Extended_Style, Class_Buffer'Address, Text_Buffer'Address,
                                  Style, X, Y, W, H, Parent_Window, System.Null_Address,
                                  Instance, System.Null_Address);
         Silent := Previous_Silent;
         if Native = System.Null_Address then
            raise GUI_Error with "CreateWindowExW failed:" & C.unsigned'Image (Last_Error);
         end if;
         if Kind in Label | Button | Text_Entry | Checkbox | Selector | Table then
            Font := New_Font (10, Styles.Normal);
            Set_Control_Font (Native, Kind, Font, Repaint => not Is_Updating (Parent));
         end if;
         if Kind = Checkbox then
            Ignored := Send_Message (Native, BM_Setcheck, Word (Width), 0);
         elsif Kind = Table then
            Ignored := Send_Message (Native, LVM_Setextendedstyle,
               LVS_EX_Fullrowselect or LVS_EX_Doublebuffer,
               LVS_EX_Fullrowselect or LVS_EX_Doublebuffer);
         end if;
         Check_Callback;
      end if;
      Next_Handle := Next_Handle + 1;
      Id := Next_Handle;
      Nodes.Append (Node'(Handle => Id, Parent => Parent, Kind => Kind,
                          Native => Native, Event => Event, Activation => Activate_Event,
                          Expand => Expand, Font => Font,
                          Padding => (if Kind = Window then 0 else 4),
                          Spacing => (if Kind = Window then 0 else 4), others => <>));
      return Id;
   exception
      when others =>
         Silent := Previous_Silent;
         if Native /= System.Null_Address then Cleanup := Destroy_Window (Native); end if;
         if Font /= System.Null_Address then Cleanup := Delete_GDI_Object (Font); end if;
         raise;
   end Create;

   overriding procedure Destroy (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind = Application then
         if Running then raise GUI_Error with "Win32 application is running"; end if;
         Events.Clear;
      elsif Item.Kind in Menu_Bar | Menu | Menu_Item then
         Destroy_Menu_Node (Item);
      else
         -- The core destroys descendants before the owner. Never retain a
         -- redraw suspension on a destroyed (or retryable) native window.
         if Item.Kind = Window then Resume_Update (Handle, Repaint => False); end if;
         if Destroy_Window (Item.Native) = 0 then
            if Item.Kind = Window and then Item.Update_Depth /= 0 then
               Redraw_Contents (Handle);
            end if;
            raise GUI_Error with "DestroyWindow failed";
         end if;
      end if;
      if Item.Brush /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Brush); end if;
      if Item.Font /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Font); end if;
      Nodes.Delete (I);
   end Destroy;

   overriding procedure Show (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Native = System.Null_Address then raise GUI_Error; end if;
      if Is_Updating (Handle) then
         -- The final layout runs on the whole frame when the outer batch
         -- ends. Showing the frozen frame here would defeat WM_SETREDRAW.
         if Item.Kind /= Window and then (Window_Style (Item.Native, -16) and WS_Visible) = 0 then
            Ignored := Show_Window (Item.Native, SW_Show);
         end if;
      else
         Arrange (Handle);
         Ignored := Show_Window (Item.Native, SW_Show);
         Redraw_Contents (Handle);
      end if;
      Check_Callback;
   end Show;

   overriding procedure Begin_Update (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind /= Window then raise GUI_Error; end if;
      if Item.Update_Depth = Natural'Last then raise GUI_Error with "Update depth exhausted"; end if;
      if Item.Update_Depth /= 0 then
         Nodes (I).Update_Depth := Item.Update_Depth + 1;
         return;
      end if;
      -- The public API batches an already shown window.
      if Is_Window_Visible (Item.Native) = 0 then return; end if;
      Nodes (I).Update_Depth := 1;
      begin
         Ignored := Send_Message (Item.Native, WM_Setredraw, 0, 0);
         Check_Callback;
      exception
         when others =>
            Resume_Update (Handle, Repaint => True);
            raise;
      end;
   end Begin_Update;

   overriding procedure End_Update (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
   begin
      if Item.Kind /= Window then raise GUI_Error; end if;
      if Item.Update_Depth = 0 then return; end if;
      if Item.Update_Depth > 1 then
         Nodes (I).Update_Depth := Item.Update_Depth - 1;
         return;
      end if;
      -- Keep the frame frozen throughout the final, non-painting layout.
      begin
         Arrange (Handle);
         Check_Callback;
      exception
         when others =>
            Resume_Update (Handle, Repaint => True);
            raise;
      end;
      Resume_Update (Handle, Repaint => True);
      Check_Callback;
   end End_Update;

   overriding procedure Run (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Message : aliased Native_Message;
      Status, Ignored : C.int;
      Result : Word;
      Event : Event_Id;
      pragma Unreferenced (Ignored, Result);
   begin
      if Running or else Item.Kind /= Application then raise GUI_Error; end if;
      Running := True;
      Check_Callback;
      while Any_Visible_Window loop
         Status := Get_Message (Message'Access, System.Null_Address, 0, 0);
         if Status < 0 then
            raise GUI_Error with "GetMessageW failed:" & C.unsigned'Image (Last_Error);
         end if;
         exit when Status = 0;
         Ignored := Translate_Message (Message'Access);
         Result := Dispatch_Message (Message'Access);
         Check_Callback;
         while not Events.Is_Empty loop
            Event := Events.First_Element;
            Events.Delete_First;
            NAT.Core.Lifetime.Dispatch_Click (Event);
            Check_Callback;
         end loop;
      end loop;
      Events.Clear;
      Running := False;
   exception
      when others =>
         Events.Clear;
         Running := False;
         raise;
   end Run;

   overriding procedure Set_Layout (Driver : in out Win32_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise GUI_Error; end if;
      if Nodes (I).Kind /= Panel then raise GUI_Error; end if;
      if Mode = Layout.Grid and then Columns = 0 then raise GUI_Error; end if;
      Nodes (I).Columns := Positive'Max (1, Columns);
      Nodes (I).Orientation := Mode;
      Nodes (I).Padding := Padding;
      Nodes (I).Spacing := Spacing;
   end Set_Layout;

   overriding procedure Set_Text (Driver : in out Win32_Driver; Handle : Handle_Type;
                                  Text : String) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Previous_Silent : constant Boolean := Silent;
      Status : C.int;
   begin
      Silent := True;
      Status := Set_Window_Text (Item.Native, Buffer'Address);
      Silent := Previous_Silent;
      if Status = 0 then raise GUI_Error with "SetWindowTextW failed"; end if;
      Check_Callback;
   exception
      when others =>
         Silent := Previous_Silent;
         raise;
   end Set_Text;

   overriding function Get_Text (Driver : in out Win32_Driver; Handle : Handle_Type)
      return String is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Length : constant C.int := Text_Length (Item.Native);
      Buffer : aliased C.wchar_array (0 .. C.size_t (Length)) :=
        (others => C.wide_nul);
      Copied : C.int;
   begin
      Copied := Read_Window_Text (Item.Native, Buffer'Address, Length + 1);
      if Copied = 0 and then Length /= 0 then raise GUI_Error with "GetWindowTextW failed"; end if;
      return UTF.Convert (C.To_Ada (Buffer));
   end Get_Text;

   procedure Enable_Button_Colours (Handle : Handle_Type) is
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind /= Button or else Item.Owner_Draw then return; end if;
      -- BM_SETSTYLE changes the native BUTTON type without recreating its HWND.
      Ignored := Silent_Message (Item.Native, BM_Setstyle, Word (BS_Ownerdraw), 0);
      if (Window_Style (Item.Native, -16) and BS_Typemask) /= BS_Ownerdraw then
         if Change_Window_Style (Item.Native, -16,
              (Window_Style (Item.Native, -16) and not BS_Typemask) or BS_Ownerdraw) = 0 then
            raise GUI_Error with "Native button style change failed";
         end if;
      end if;
      Nodes (I).Owner_Draw := True;
   end Enable_Button_Colours;

   overriding procedure Set_Background (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      RGB : constant C.unsigned := C.unsigned (Color.Red) + 256 * C.unsigned (Color.Green)
        + 65_536 * C.unsigned (Color.Blue);
      Brush : System.Address;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind = Table then
         if Silent_Message (Item.Native, LVM_Setbkcolor, 0, Word (RGB)) = 0
           or else Silent_Message (Item.Native, LVM_Settextbkcolor, 0, Word (RGB)) = 0
         then
            raise GUI_Error with "Win32 table background failed";
         end if;
      elsif Item.Kind in Window | Panel | Label | Text_Entry | Button then
         Brush := Create_Brush (RGB);
         if Brush = System.Null_Address then raise GUI_Error with "CreateSolidBrush failed"; end if;
         begin
            Enable_Button_Colours (Handle);
         exception
            when others =>
               Ignored := Delete_GDI_Object (Brush);
               raise;
         end;
         Nodes (I).Brush := Brush;
         Nodes (I).Background := RGB;
         if Item.Brush /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Brush); end if;
         Ignored := Invalidate (Item.Native, System.Null_Address, 1);
      end if;
      -- Selectors and checkboxes retain their system colours.
   end Set_Background;

   overriding procedure Set_Foreground (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      RGB : constant C.unsigned := C.unsigned (Color.Red) + 256 * C.unsigned (Color.Green)
        + 65_536 * C.unsigned (Color.Blue);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind = Table then
         if Silent_Message (Item.Native, LVM_Settextcolor, 0, Word (RGB)) = 0 then
            raise GUI_Error with "Win32 table foreground failed";
         end if;
      elsif Item.Kind in Label | Text_Entry | Button then
         Enable_Button_Colours (Handle);
         Nodes (I).Foreground := RGB;
         Nodes (I).Has_Foreground := True;
         Ignored := Invalidate (Item.Native, System.Null_Address, 1);
      end if;
   end Set_Foreground;

   overriding procedure Set_Left_Aligned (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      -- STATIC labels are left-aligned by default.
      if Item.Kind = Button then
         if not Item.Owner_Draw then
            if Change_Window_Style (Item.Native, -16,
                 (Window_Style (Item.Native, -16) and not 16#0300#) or 16#0100#) = 0 then
               raise GUI_Error with "SetWindowLongW alignment failed";
            end if;
         end if;
         Nodes (I).Left_Aligned := True;
         Ignored := Invalidate (Item.Native, System.Null_Address, 1);
      end if;
   end Set_Left_Aligned;

   overriding procedure Set_Minimum_Size (Driver : in out Win32_Driver; Handle : Handle_Type;
                                          Width, Height : Natural) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise GUI_Error; end if;
      Nodes (I).Min_Width := Width;
      Nodes (I).Min_Height := Height;
   end Set_Minimum_Size;

   procedure Apply_Font (Handle : Handle_Type; Size : Positive; Weight : Styles.Font_Weight_Type) is
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Font : System.Address;
      Deleted : C.int;
      pragma Unreferenced (Deleted);
   begin
      if Item.Font /= System.Null_Address and then Item.Font_Size = Size
        and then Item.Font_Weight = Weight then return; end if;
      -- The preview uses Windows logical 96-DPI units consistently with layout.
      Font := New_Font (Size, Weight);
      Nodes (I).Font := Font;
      Nodes (I).Font_Size := Size;
      Nodes (I).Font_Weight := Weight;
      Set_Control_Font (Item.Native, Item.Kind, Font, Repaint => not Is_Updating (Handle));
      if Item.Font /= System.Null_Address then Deleted := Delete_GDI_Object (Item.Font); end if;
      Check_Callback;
   end Apply_Font;

   overriding procedure Set_Font_Size (Driver : in out Win32_Driver; Handle : Handle_Type; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      Apply_Font (Handle, Size, Get_Node (Handle).Font_Weight);
   end Set_Font_Size;

   overriding procedure Set_Font_Weight (Driver : in out Win32_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Font (Handle, Get_Node (Handle).Font_Size, Weight);
   end Set_Font_Weight;

   overriding procedure Set_Checked (Driver : in out Win32_Driver; Handle : Handle_Type; Checked : Boolean) is
      pragma Unreferenced (Driver);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Silent_Message (Get_Node (Handle).Native, BM_Setcheck,
                                 (if Checked then 1 else 0), 0);
   end Set_Checked;

   overriding function Is_Checked (Driver : in out Win32_Driver; Handle : Handle_Type) return Boolean is
      pragma Unreferenced (Driver);
   begin
      return Send_Message (Get_Node (Handle).Native, BM_Getcheck, 0, 0) = 1;
   end Is_Checked;

   overriding procedure Add_Item (Driver : in out Win32_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
   begin
      if Silent_Message (Target, CB_Addstring, 0,
                         SSE.To_Integer (Buffer'Address)) > Word (Natural'Last)
      then
         raise GUI_Error with "CB_ADDSTRING failed";
      end if;
      Refresh_Selector (Target);
   end Add_Item;

   overriding procedure Clear_Items (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Silent_Message (Target, CB_Resetcontent, 0, 0);
      Refresh_Selector (Target);
   end Clear_Items;

   overriding procedure Set_Selected (Driver : in out Win32_Driver; Handle : Handle_Type; Index : Natural) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Result : Word;
   begin
      if Index > Native_Count (Send_Message (Target, CB_Getcount, 0, 0)) then
         raise GUI_Error with "Invalid selector index";
      end if;
      Result := Silent_Message (Target, CB_Setcursel, (if Index = 0 then No_Index else Word (Index - 1)), 0);
      if Index /= 0 and then Result /= Word (Index - 1) then
         raise GUI_Error with "CB_SETCURSEL failed";
      end if;
   end Set_Selected;

   overriding function Get_Selected (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Result : constant Word := Send_Message (Get_Node (Handle).Native, CB_Getcursel, 0, 0);
   begin
      return (if Result = No_Index then 0 else Native_Count (Result) + 1);
   end Get_Selected;

   function Row_Count (Target : HWND) return Natural is
     (Native_Count (Send_Message (Target, LVM_Getitemcount, 0, 0)));

   function Column_Count (Target : HWND) return Natural is
      Header : constant HWND := SSE.To_Address (Send_Message (Target, LVM_Getheader, 0, 0));
   begin
      return (if Header = System.Null_Address then 0
              else Native_Count (Send_Message (Header, HDM_Getitemcount, 0, 0)));
   end Column_Count;

   function Selected_Row (Target : HWND) return Natural is
      Result : constant Word := Send_Message (Target, LVM_Getnextitem, No_Index, LVNI_Selected);
   begin
      return (if Result = No_Index then 0 else Native_Count (Result) + 1);
   end Selected_Row;

   procedure Select_Row (Target : HWND; Row : Natural) is
      Item : aliased LV_Item := (State_Mask => LVIS_Selected or LVIS_Focused, others => <>);
   begin
      if Row_Count (Target) = 0 then return; end if;
      if Silent_Message (Target, LVM_Setitemstate, No_Index, SSE.To_Integer (Item'Address)) = 0 then
         raise GUI_Error with "Win32 table deselection failed";
      end if;
      if Row /= 0 then
         Item.State := LVIS_Selected or LVIS_Focused;
         if Silent_Message (Target, LVM_Setitemstate, Word (Row - 1), SSE.To_Integer (Item'Address)) = 0 then
            raise GUI_Error with "Win32 table selection failed";
         end if;
      end if;
   end Select_Row;

   procedure Set_Cell (Target : HWND; Row, Column : Positive; Text : String) is
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Item : aliased LV_Item := (Subitem => C.int (Column - 1), Text => Buffer'Address, others => <>);
   begin
      if Silent_Message (Target, LVM_Setitemtext, Word (Row - 1), SSE.To_Integer (Item'Address)) = 0 then
         raise GUI_Error with "LVM_SETITEMTEXTW failed";
      end if;
   end Set_Cell;

   overriding procedure Table_Add_Column (Driver : in out Win32_Driver; Handle : Handle_Type; Title : String; Width : Positive) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      Column : aliased LV_Column := (Mask => LVCF_Width or LVCF_Text, Width => C.int (Width),
                                   Text => Buffer'Address, others => <>);
      Result : constant Word := Silent_Message (Target, LVM_Insertcolumn, Word (Column_Count (Target)),
                                                SSE.To_Integer (Column'Address));
   begin
      if Result > Word (Natural'Last) then raise GUI_Error with "LVM_INSERTCOLUMNW failed"; end if;
      -- Ensure a header created lazily with the first column uses the row font.
      if Result = 0 and then Get_Node (Handle).Font /= System.Null_Address then
         Set_Control_Font (Target, Table, Get_Node (Handle).Font, Repaint => not Is_Updating (Handle));
      end if;
   end Table_Add_Column;

   overriding procedure Table_Set_Column_Width (Driver : in out Win32_Driver; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Silent_Message (Get_Node (Handle).Native, LVM_Setcolumnwidth,
                         Word (Column - 1), Word (Width)) = 0
      then
         raise GUI_Error with "LVM_SETCOLUMNWIDTH failed";
      end if;
   end Table_Set_Column_Width;

   overriding procedure Table_Add_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array) is
      pragma Unreferenced (Driver);
      use Ada.Strings.Unbounded;
      Target : constant HWND := Get_Node (Handle).Native;
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (To_String (Cells (Cells'First))));
      Item : aliased LV_Item := (Mask => LVIF_Text, Index => C.int (Row_Count (Target)),
                                Text => Buffer'Address, others => <>);
      Index : Word := No_Index;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Index := Silent_Message (Target, LVM_Insertitem, 0, SSE.To_Integer (Item'Address));
      if Index > Word (Natural'Last - 1) then raise GUI_Error with "LVM_INSERTITEMW failed"; end if;
      for I in Cells'Range loop
         if I /= Cells'First then
            Set_Cell (Target, Positive (Index + 1), I - Cells'First + 1, To_String (Cells (I)));
         end if;
      end loop;
   exception
      when others =>
         if Index <= Word (Natural'Last - 1) then
            Ignored := Silent_Message (Target, LVM_Deleteitem, Index, 0);
         end if;
         raise;
   end Table_Add_Row;

   overriding procedure Table_Remove_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Positive) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Previous : constant Natural := Selected_Row (Target);
      Selection : constant Natural := (if Previous = Row then 0
         elsif Previous > Row then Previous - 1 else Previous);
   begin
      if Silent_Message (Target, LVM_Deleteitem, Word (Row - 1), 0) = 0 then
         raise GUI_Error with "LVM_DELETEITEM failed";
      end if;
      if Selected_Row (Target) /= Selection then Select_Row (Target, Selection); end if;
   end Table_Remove_Row;

   overriding procedure Table_Set_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String) is
      pragma Unreferenced (Driver);
   begin
      Set_Cell (Get_Node (Handle).Native, Row, Column, Text);
   end Table_Set_Cell;

   overriding function Table_Get_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive) return String is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Capacity : C.int := 256;
   begin
      loop
         declare
            Buffer : aliased C.wchar_array (0 .. C.size_t (Capacity - 1)) := (others => C.wide_nul);
            Item : aliased LV_Item := (Subitem => C.int (Column - 1), Text => Buffer'Address,
                                      Text_Max => Capacity, others => <>);
            Copied : constant Word := Send_Message (Target, LVM_Getitemtext,
               Word (Row - 1), SSE.To_Integer (Item'Address));
         begin
            if Copied < Word (Capacity - 1) then return UTF.Convert (C.To_Ada (Buffer)); end if;
         end;
         if Capacity > C.int'Last / 2 then raise GUI_Error with "Win32 table text too long"; end if;
         Capacity := Capacity * 2;
      end loop;
   end Table_Get_Cell;

   overriding procedure Table_Clear (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
   begin
      if Row_Count (Target) /= 0 and then Silent_Message (Target, LVM_Deleteallitems, 0, 0) = 0 then
         raise GUI_Error with "LVM_DELETEALLITEMS failed";
      end if;
   end Table_Clear;

   overriding function Table_Row_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Row_Count (Get_Node (Handle).Native);
   end Table_Row_Count;

   overriding function Table_Column_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Column_Count (Get_Node (Handle).Native);
   end Table_Column_Count;

   overriding procedure Table_Select_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Natural) is
      pragma Unreferenced (Driver);
   begin
      Select_Row (Get_Node (Handle).Native, Row);
   end Table_Select_Row;

   overriding function Table_Selected_Row (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Selected_Row (Get_Node (Handle).Native);
   end Table_Selected_Row;

   overriding procedure Menu_Add_Separator (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
   begin
      if Native_Append_Menu (Item.Native, MF_Separator, 0, System.Null_Address) = 0 then
         raise GUI_Error with "AppendMenuW separator failed";
      end if;
      Redraw_Menu (Handle);
   end Menu_Add_Separator;

   overriding function Message_Dialog (Driver : in out Win32_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver);
      Caption : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      -- MB_YESNO | MB_ICONQUESTION | MB_DEFBUTTON2; default to No for deletion.
      Flags : constant C.unsigned :=
        (if Confirm then 16#124# else
           (case Kind is
              when Dialogs.Information => 16#40#,
              when Dialogs.Warning => 16#30#,
              when Dialogs.Error => 16#10#));
      Result : constant C.int := Native_Message_Box (Get_Node (Parent).Native, Buffer'Address,
                                                     Caption'Address, Flags);
   begin
      Check_Callback;
      if Result = 0 then raise GUI_Error with "MessageBoxW failed"; end if;
      return (if (Confirm and then Result = 6) or else (not Confirm and then Result = 1)
              then Dialogs.Accepted else Dialogs.Cancelled);
   end Message_Dialog;

   overriding function File_Dialog (Driver : in out Win32_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver, Parent, Title, Default_Name, Mode);
   begin
      return (raise GUI_Error with "Win32 preview: File_Dialog not implemented");
   end File_Dialog;

   overriding procedure Dialog_Add_Button (Driver : in out Win32_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver, Handle, Text, Result);
   begin
      raise GUI_Error with "Win32 preview: Dialog_Add_Button not implemented";
   end Dialog_Add_Button;

   overriding function Show_Modal (Driver : in out Win32_Driver; Handle : Handle_Type) return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Show_Modal not implemented");
   end Show_Modal;

   overriding procedure End_Modal (Driver : in out Win32_Driver; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver, Handle, Result);
   begin
      raise GUI_Error with "Win32 preview: End_Modal not implemented";
   end End_Modal;

   Instance_Driver : aliased Win32_Driver;
   function Driver return not null access Driver_Type'Class is (Instance_Driver'Access);
end NAT.Backend.Selected;
