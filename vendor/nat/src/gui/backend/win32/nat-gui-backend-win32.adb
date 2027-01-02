with Ada.Containers.Vectors;
with Ada.Unchecked_Conversion;
with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding.Conversions;
with Interfaces.C;
with System;
with System.Storage_Elements;
with System.Address_To_Access_Conversions;

package body NAT.GUI.Backend.Win32 is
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
   use type SSE.Storage_Offset;
   use type System.Address;

   -- The HWND registry and widget kinds remain implementation-local.
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab, Response_Button);
   type File_Dialog_Mode is (Open_Mode, Save_Mode, Directory_Mode);
   type Native_State is null record;
   Backend_State : Native_State;
   Emit_Event : Event_Handler := null;
   In_Closing_Dialog : Event_Query := null;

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

   type Bitmap_Info_Header is record
      Size : C.unsigned;
      Width, Height : C.long;
      Planes, Bit_Count : C.unsigned_short;
      Compression, Size_Image : C.unsigned;
      X_Pels_Per_Meter, Y_Pels_Per_Meter : C.long;
      Colors_Used, Colors_Important : C.unsigned;
   end record with Convention => C;

   type Blend_Function is record
      Operation, Flags, Constant_Alpha, Alpha_Format : C.unsigned_char;
   end record with Convention => C_Pass_By_Copy;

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

   -- MINMAXINFO: five native POINT values, including the resize limits.
   type Min_Max_Info is record
      Reserved, Max_Size, Max_Position, Min_Track_Size, Max_Track_Size : Native_Point;
   end record with Convention => C;
   package Min_Max_Access is new System.Address_To_Access_Conversions (Min_Max_Info);
   use type Min_Max_Access.Object_Pointer;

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

   type TC_Item is record
      Mask, State, State_Mask : C.unsigned := 0;
      Text : System.Address := System.Null_Address;
      Text_Max, Image : C.int := 0;
      Param : Word := 0;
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

   -- Native NMCUSTOMDRAW and the prefix of NMLVCUSTOMDRAW, through clrTextBk.
   type Custom_Draw is record
      Header : Notify_Header;
      Stage : C.unsigned;
      DC : System.Address;
      Area : Rect;
      Item_Spec : Word;
      Item_State : C.unsigned;
      Item_Param : Word;
   end record with Convention => C;
   type List_Custom_Draw is record
      Draw : Custom_Draw;
      Text_Color, Background_Color : C.unsigned;
   end record with Convention => C;
   package List_Draw_Access is new System.Address_To_Access_Conversions (List_Custom_Draw);

   function Init_Controls (Item : access Common_Controls) return C.int
     with Import, Convention => C, External_Name => "InitCommonControlsEx";
   function Native_Create_Menu return System.Address
     with Import, Convention => C, External_Name => "CreateMenu";
   function Native_Create_Popup return System.Address
     with Import, Convention => C, External_Name => "CreatePopupMenu";
   function Native_Get_Menu (Target : HWND) return System.Address
     with Import, Convention => C, External_Name => "GetMenu";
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
   function Is_Iconic (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "IsIconic";
   function Is_Zoomed (Target : HWND) return C.int
     with Import, Convention => C, External_Name => "IsZoomed";
   function Adjust_Window_Rect (Area : access Rect; Style : C.unsigned;
                                Has_Menu : C.int; Extended_Style : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "AdjustWindowRectEx";
   function Client_Rect (Target : HWND; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetClientRect";
   function Window_Rect (Target : HWND; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetWindowRect";
   function Is_Dialog_Message (Target : HWND; Item : access Native_Message) return C.int
     with Import, Convention => C, External_Name => "IsDialogMessageW";
   function Get_Ancestor (Target : HWND; Flags : C.unsigned) return HWND
     with Import, Convention => C, External_Name => "GetAncestor";
   function Get_Focus return HWND
     with Import, Convention => C, External_Name => "GetFocus";
   function Set_Active_Window (Target : HWND) return HWND
     with Import, Convention => C, External_Name => "SetActiveWindow";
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
   function Create_DIB (DC, Info : System.Address; Usage : C.unsigned;
                        Bits : access System.Address; Section : System.Address;
                        Offset : C.unsigned) return System.Address
     with Import, Convention => C, External_Name => "CreateDIBSection";
   function Create_Memory_DC (DC : System.Address) return System.Address
     with Import, Convention => C, External_Name => "CreateCompatibleDC";
   function Delete_DC (DC : System.Address) return C.int
     with Import, Convention => C, External_Name => "DeleteDC";
   function Blend (Dest : System.Address; X, Y, W, H : C.int;
                   Source : System.Address; SX, SY, SW, SH : C.int;
                   Mode : Blend_Function) return C.int
     with Import, Convention => C, External_Name => "AlphaBlend";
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
   function Text_Extent (DC, Text : System.Address; Length : C.int;
                         Size : access Native_Point) return C.int
     with Import, Convention => C, External_Name => "GetTextExtentPoint32W";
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

   -- IFileDialog / IShellItem use the Windows x64 COM ABI. Bind the
   -- common interface (also implemented by IFileOpenDialog and IFileSaveDialog).
   type Guid_Bytes is array (1 .. 8) of C.unsigned_char with Convention => C;
   type GUID is record
      Data1 : C.unsigned;
      Data2, Data3 : C.unsigned_short;
      Data4 : Guid_Bytes;
   end record with Convention => C;

   CLSID_File_Open : aliased constant GUID :=
     (16#DC1C5A9C#, 16#E88A#, 16#4DDE#, (16#A5#, 16#A1#, 16#60#, 16#F8#, 16#2A#, 16#20#, 16#AE#, 16#F7#));
   CLSID_File_Save : aliased constant GUID :=
     (16#C0B4E2F3#, 16#BA21#, 16#4773#, (16#8D#, 16#BA#, 16#33#, 16#5E#, 16#C9#, 16#46#, 16#EB#, 16#8B#));
   IID_File_Dialog : aliased constant GUID :=
     (16#42F85136#, 16#DB7E#, 16#439C#, (16#85#, 16#F1#, 16#E4#, 16#07#, 16#5D#, 16#13#, 16#5F#, 16#C8#));

   CLSID_WIC_Factory : aliased constant GUID :=
     (16#CACAF262#, 16#9370#, 16#4615#, (16#A1#, 16#3B#, 16#9F#, 16#55#, 16#39#, 16#DA#, 16#4C#, 16#0A#));
   IID_WIC_Factory : aliased constant GUID :=
     (16#EC5EC8A9#, 16#C395#, 16#4314#, (16#9C#, 16#77#, 16#54#, 16#D7#, 16#A9#, 16#35#, 16#FF#, 16#70#));
   WIC_PNG : constant GUID :=
     (16#1B7CFAF4#, 16#713F#, 16#473C#, (16#BB#, 16#CD#, 16#61#, 16#37#, 16#42#, 16#5F#, 16#AE#, 16#AF#));
   WIC_PBGRA : aliased constant GUID :=
     (16#6FDDC324#, 16#4E03#, 16#4BFE#, (16#B1#, 16#85#, 16#3D#, 16#77#, 16#76#, 16#8D#, 16#C9#, 16#10#));

   function Memory_Stream (Data : System.Address; Size : C.unsigned) return System.Address
     with Import, Convention => C, External_Name => "SHCreateMemStream";
   function WIC_Convert (Format, Source : System.Address;
                         Converted : access System.Address) return C.long
     with Import, Convention => C, External_Name => "WICConvertBitmapSource";

   function COM_Initialize (Reserved : System.Address; Mode : C.unsigned) return C.long
     with Import, Convention => C, External_Name => "CoInitializeEx";
   procedure COM_Uninitialize
     with Import, Convention => C, External_Name => "CoUninitialize";
   function COM_Create (Class_Id, Outer : System.Address; Context : C.unsigned;
                        Interface_Id : System.Address; Object : access System.Address) return C.long
     with Import, Convention => C, External_Name => "CoCreateInstance";
   procedure COM_Free (Memory : System.Address)
     with Import, Convention => C, External_Name => "CoTaskMemFree";
   function Wide_Length (Text : System.Address) return C.int
     with Import, Convention => C, External_Name => "lstrlenW";

   package Address_Access is new System.Address_To_Access_Conversions (System.Address);
   type COM_Release_Method is access function (Object : System.Address) return C.unsigned
     with Convention => C;
   type COM_Show_Method is access function (Object : System.Address; Owner : HWND) return C.long
     with Convention => C;
   type COM_Set_Options_Method is access function (Object : System.Address; Options : C.unsigned) return C.long
     with Convention => C;
   type COM_Get_Options_Method is access function (Object : System.Address; Options : access C.unsigned) return C.long
     with Convention => C;
   type COM_Set_Text_Method is access function (Object, Text : System.Address) return C.long
     with Convention => C;
   type COM_Get_Result_Method is access function (Object : System.Address; Value : access System.Address) return C.long
     with Convention => C;
   type COM_Get_Name_Method is access function (Object : System.Address; Format : C.unsigned;
                                                 Value : access System.Address) return C.long
     with Convention => C;
   function As_Release is new Ada.Unchecked_Conversion (System.Address, COM_Release_Method);
   function As_Show is new Ada.Unchecked_Conversion (System.Address, COM_Show_Method);
   function As_Set_Options is new Ada.Unchecked_Conversion (System.Address, COM_Set_Options_Method);
   function As_Get_Options is new Ada.Unchecked_Conversion (System.Address, COM_Get_Options_Method);
   function As_Set_Text is new Ada.Unchecked_Conversion (System.Address, COM_Set_Text_Method);
   function As_Get_Result is new Ada.Unchecked_Conversion (System.Address, COM_Get_Result_Method);
   function As_Get_Name is new Ada.Unchecked_Conversion (System.Address, COM_Get_Name_Method);

   type WIC_Decoder_Method is access function
     (Object, Stream, Vendor : System.Address; Options : C.unsigned;
      Decoder : access System.Address) return C.long with Convention => C;
   type WIC_Format_Method is access function
     (Object : System.Address; Format : access GUID) return C.long with Convention => C;
   type WIC_Frame_Method is access function
     (Object : System.Address; Index : C.unsigned;
      Frame : access System.Address) return C.long with Convention => C;
   type WIC_Size_Method is access function
     (Object : System.Address; Width, Height : access C.unsigned) return C.long with Convention => C;
   type WIC_Copy_Method is access function
     (Object, Area : System.Address; Stride, Size : C.unsigned;
      Data : System.Address) return C.long with Convention => C;
   function As_WIC_Decoder is new Ada.Unchecked_Conversion (System.Address, WIC_Decoder_Method);
   function As_WIC_Format is new Ada.Unchecked_Conversion (System.Address, WIC_Format_Method);
   function As_WIC_Frame is new Ada.Unchecked_Conversion (System.Address, WIC_Frame_Method);
   function As_WIC_Size is new Ada.Unchecked_Conversion (System.Address, WIC_Size_Method);
   function As_WIC_Copy is new Ada.Unchecked_Conversion (System.Address, WIC_Copy_Method);

   -- IWICImagingFactory::CreateDecoderFromStream, IWICBitmapDecoder methods,
   -- and IWICBitmapSource methods (IUnknown occupies slots 0..2).
   WIC_Decoder_Slot : constant := 4;
   WIC_Format_Slot : constant := 5;
   WIC_Frame_Slot : constant := 13;
   WIC_Size_Slot : constant := 3;
   WIC_Copy_Slot : constant := 7;

   -- Vtable slots include the three IUnknown methods.
   COM_Release_Slot : constant := 2;
   File_Show_Slot : constant := 3;
   File_Set_Options_Slot : constant := 9;
   File_Get_Options_Slot : constant := 10;
   File_Set_Name_Slot : constant := 15;
   File_Set_Title_Slot : constant := 17;
   File_Get_Result_Slot : constant := 20;
   Shell_Get_Display_Name_Slot : constant := 5;
   FOS_Overwriteprompt : constant C.unsigned := 16#0000_0002#;
   FOS_Nochangedir : constant C.unsigned := 16#0000_0008#;
   FOS_Pickfolders : constant C.unsigned := 16#0000_0020#;
   FOS_Forcefilesystem : constant C.unsigned := 16#0000_0040#;
   FOS_Pathmustexist : constant C.unsigned := 16#0000_0800#;
   FOS_Filemustexist : constant C.unsigned := 16#0000_1000#;
   SIGDN_Filesyspath : constant C.unsigned := 16#8005_8000#;
   HRESULT_Cancelled : constant C.long := -2147023673; -- HRESULT_FROM_WIN32(ERROR_CANCELLED)

   DM_Getdefid : constant C.unsigned := 16#0400#;
   DM_Setdefid : constant C.unsigned := 16#0401#;
   DC_Hasdefid : constant Word := 16#534B_0001#; -- DC_HASDEFID in high word, IDOK in low word
   WM_Size    : constant C.unsigned := 16#0005#;
   WM_Getminmaxinfo : constant C.unsigned := 16#0024#;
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
   WM_Keydown       : constant C.unsigned := 16#0100#;
   WM_Syskeydown    : constant C.unsigned := 16#0104#;
   WM_Changeuistate : constant C.unsigned := 16#0127#;
   WM_Queryuistate  : constant C.unsigned := 16#0129#;
   WM_Lbuttondown   : constant C.unsigned := 16#0201#;
   WM_Lbuttondblclk : constant C.unsigned := 16#0203#;
   WM_Rbuttondown   : constant C.unsigned := 16#0204#;
   WM_Rbuttondblclk : constant C.unsigned := 16#0206#;
   WM_Mbuttondown   : constant C.unsigned := 16#0207#;
   WM_Mbuttondblclk : constant C.unsigned := 16#0209#;
   WM_Xbuttondown   : constant C.unsigned := 16#020B#;
   WM_Xbuttondblclk : constant C.unsigned := 16#020D#;
   VK_Tab           : constant Word := 9;
   GA_Root          : constant C.unsigned := 2;
   UIS_Set          : constant Word := 1;
   UIS_Clear        : constant Word := 2;
   UISF_Hidefocus   : constant Word := 1;
   WS_Child         : constant C.unsigned := 16#4000_0000#;
   WS_Visible       : constant C.unsigned := 16#1000_0000#;
   WS_Disabled      : constant C.unsigned := 16#0800_0000#;
   WS_Clipchildren  : constant C.unsigned := 16#0200_0000#;
   WS_Clipsiblings  : constant C.unsigned := 16#0400_0000#;
   WS_Popup         : constant C.unsigned := 16#8000_0000#;
   WS_Caption       : constant C.unsigned := 16#00C0_0000#;
   WS_Sysmenu       : constant C.unsigned := 16#0008_0000#;
   WS_Thickframe    : constant C.unsigned := 16#0004_0000#;
   WS_Ex_Controlparent : constant C.unsigned := 16#0001_0000#;
   WS_Ex_Dlgmodalframe : constant C.unsigned := 16#0000_0001#;
   WS_Tabstop       : constant C.unsigned := 16#0001_0000#;
   WS_Overlapped    : constant C.unsigned := 16#00CF_0000#;
   WS_Ex_Clientedge : constant C.unsigned := 16#0000_0200#;
   ES_Autohscroll   : constant C.unsigned := 16#0080#;
   WS_Vscroll       : constant C.unsigned := 16#0020_0000#;
   BS_Defpushbutton : constant C.unsigned := 1;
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
   SWP_Noredraw : constant C.unsigned := 16#0008#;
   SWP_Noactivate : constant C.unsigned := 16#0010#;
   CBN_Selchange : constant Word := 1;
   LVM_First : constant C.unsigned := 16#1000#;
   LVM_Setbkcolor : constant C.unsigned := LVM_First + 1;
   LVM_Getitemcount : constant C.unsigned := LVM_First + 4;
   LVM_Deleteitem : constant C.unsigned := LVM_First + 8;
   LVM_Deleteallitems : constant C.unsigned := LVM_First + 9;
   LVM_Getnextitem : constant C.unsigned := LVM_First + 12;
   LVM_Redrawitems : constant C.unsigned := LVM_First + 21;
   LVM_Setcolumnwidth : constant C.unsigned := LVM_First + 30;
   LVM_Getheader : constant C.unsigned := LVM_First + 31;
   LVM_Settextcolor : constant C.unsigned := LVM_First + 36;
   LVM_Settextbkcolor : constant C.unsigned := LVM_First + 38;
   LVM_Setitemstate : constant C.unsigned := LVM_First + 43;
   LVM_Setextendedstyle : constant C.unsigned := LVM_First + 54;
   LVM_Setitem : constant C.unsigned := LVM_First + 76;
   LVM_Insertitem : constant C.unsigned := LVM_First + 77;
   LVM_Setcolumn : constant C.unsigned := LVM_First + 96;
   LVM_Insertcolumn : constant C.unsigned := LVM_First + 97;
   LVM_Getitemtext : constant C.unsigned := LVM_First + 115;
   LVM_Setitemtext : constant C.unsigned := LVM_First + 116;
   HDM_Getitemcount : constant C.unsigned := 16#1200#;
   LVIF_Text : constant C.unsigned := 1;
   LVIF_Param : constant C.unsigned := 4;
   LVIF_State : constant C.unsigned := 8;
   LVIS_Focused : constant C.unsigned := 1;
   LVIS_Selected : constant C.unsigned := 2;
   LVNI_Selected : constant Word := 2;
   LVCF_Width : constant C.unsigned := 2;
   LVCF_Text : constant C.unsigned := 4;
   LVN_Columnclick : constant C.unsigned := 16#FFFF_FF94#; -- -108
   LVN_Itemchanged : constant C.unsigned := 16#FFFF_FF9B#; -- -101
   LVN_Itemactivate : constant C.unsigned := 16#FFFF_FF8E#; -- -114
   NM_Customdraw : constant C.unsigned := 16#FFFF_FFF4#; -- -12
   CDDS_Prepaint : constant C.unsigned := 1;
   CDDS_Itemprepaint : constant C.unsigned := 16#0001_0001#;
   CDIS_Selected : constant C.unsigned := 1;
   CDRF_Newfont : constant Word := 2;
   CDRF_Notifyitemdraw : constant Word := 32;
   TCM_First : constant C.unsigned := 16#1300#;
   TCM_Getitemcount : constant C.unsigned := TCM_First + 4;
   TCM_Deleteitem : constant C.unsigned := TCM_First + 8;
   TCM_Getcursel : constant C.unsigned := TCM_First + 11;
   TCM_Setcursel : constant C.unsigned := TCM_First + 12;
   TCM_Adjustrect : constant C.unsigned := TCM_First + 40;
   TCM_Insertitem : constant C.unsigned := TCM_First + 62; -- Unicode
   TCIF_Text : constant C.unsigned := 1;
   TCN_Selchange : constant C.unsigned := 16#FFFF_FDD9#; -- -551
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

   package Event_Vectors is new Ada.Containers.Vectors (Positive, Event_Id);
   type Node is record
      Handle : Handle_Type;
      Parent : Handle_Type;
      Kind : Kind_Type;
      Native : HWND := System.Null_Address;
      Event, Activation : Event_Id := No_Event;
      Menu_Command : Word := 0;
      Response : Dialog_Result_Type := Cancelled;
      Modal_Disabled : Boolean := False; -- restore only windows disabled by us
      Page_Title : Ada.Strings.Unbounded.Unbounded_String;
      Orientation : Layout_Type := Vertical;
      Padding, Spacing : Natural := 4;
      Expand : Boolean := True;
      Expansion_Set, Expand_Horizontal, Expand_Vertical : Boolean := False;
      Columns : Positive := 1;
      Min_Width, Min_Height : Natural := 0;
      Brush, Font : System.Address := System.Null_Address;
      Icon_Bitmap : System.Address := System.Null_Address;
      Icon_Width, Icon_Height : Natural := 0;
      Background, Foreground : C.unsigned := 0;
      Has_Foreground : Boolean := False;
      Owner_Draw : Boolean := False;
      Alignment : Text_Alignment_Type := Center;
      Update_Depth : Natural := 0; -- Only used by already shown frames.
      Font_Size : Positive := 10;
      Font_Weight : Font_Weight_Type := Normal;
      Column_Events : Event_Vectors.Vector;
   end record;
   package Node_Vectors is new Ada.Containers.Vectors (Positive, Node);
   Nodes : Node_Vectors.Vector;
   Events : Event_Vectors.Vector;
   Next_Handle : Handle_Type := No_Handle;
   Next_Menu_Command : Word := 0;
   Running, Stop_Requested, Modal_Active : Boolean := False;
   Active_Dialog : Handle_Type := No_Handle;
   Modal_Done : Boolean := False;
   Modal_Result : Dialog_Result_Type := Cancelled;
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

   -- Update native focus cues before the input is dispatched. The window
   -- owns its UI state and DefWindowProc propagates updates to its children.
   -- The actual focus, WS_TABSTOP and native activation are unchanged.
   procedure Dispatch_Queued_Message
     (Item : access Native_Message;
      Dialog_Window : HWND := System.Null_Address) is
      Root : HWND := System.Null_Address;
      Focus : HWND;
      Index : Natural;
      Action : Word := 0;
      Ignored : C.int;
      Ignored_Message : Word;
      pragma Unreferenced (Ignored, Ignored_Message);
   begin
      case Item.Message is
         when WM_Lbuttondown | WM_Lbuttondblclk |
              WM_Rbuttondown | WM_Rbuttondblclk |
              WM_Mbuttondown | WM_Mbuttondblclk |
              WM_Xbuttondown | WM_Xbuttondblclk =>
            Action := UIS_Set;
         when WM_Keydown | WM_Syskeydown =>
            Action := UIS_Clear;
         when others => null;
      end case;

      if Action /= 0 and then Item.Target /= System.Null_Address then
         Root := Get_Ancestor (Item.Target, GA_Root);
         Index := Find_Native (Root);
         if Index = 0 or else Nodes (Index).Kind not in Window | Dialog then
            Root := System.Null_Address;
         elsif ((Send_Message (Root, WM_Queryuistate, 0, 0) and UISF_Hidefocus) /= 0)
           /= (Action = UIS_Set)
         then
            Ignored_Message := Send_Message
              (Root, WM_Changeuistate, Action or (UISF_Hidefocus * 16#1_0000#), 0);
            -- Repaint even when the mouse is pressed on an already focused
            -- owner-draw button (no subsequent focus-change notification).
            Focus := Get_Focus;
            if Focus /= System.Null_Address and then Get_Ancestor (Focus, GA_Root) = Root then
               Ignored := Invalidate (Focus, System.Null_Address, 0);
            end if;
         end if;
      end if;

      if Dialog_Window /= System.Null_Address then
         if Is_Dialog_Message (Dialog_Window, Item) /= 0 then return; end if;
      elsif Root /= System.Null_Address and then Item.Message = WM_Keydown
        and then Item.W_Param = VK_Tab
      then
         -- Normal windows also contain tab-stop controls. Only route Tab
         -- here; retain the ordinary dispatch for all other keys.
         if Is_Dialog_Message (Root, Item) /= 0 then return; end if;
      end if;
      Ignored := Translate_Message (Item);
      Ignored_Message := Dispatch_Message (Item);
   end Dispatch_Queued_Message;

   function Get_Node (Handle : Handle_Type) return Node is
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise Backend_Error with "Invalid Win32 handle"; end if;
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
         if Nodes (I).Kind = Dialog then return 0; end if;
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
         raise Backend_Error with "Win32 control count failed";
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
     (Item.Parent = Parent and then Item.Kind not in Menu_Bar | Menu | Menu_Item | Dialog | Response_Button);

   function Tab_Selected (Target : HWND) return Tab_Selection is
      Index : constant Word := Send_Message (Target, TCM_Getcursel, 0, 0);
   begin
      return (if Index = No_Index then No_Tab else Native_Count (Index) + 1);
   end Tab_Selected;

   -- Pages follow insertion order in the local registry, just as in the
   -- native control. No duplicate selection state is stored.
   function Tab_Position (Item : Node) return Tab_Index is
      Position : Natural := 0;
   begin
      for Child of Nodes loop
         if Child.Kind = Tab and then Child.Parent = Item.Parent then
            Position := Position + 1;
            if Child.Handle = Item.Handle then return Position; end if;
         end if;
      end loop;
      raise Backend_Error with "Win32 tab not found";
   end Tab_Position;

   procedure Set_Tab_Selection (Target : HWND; Index : Tab_Selection) is
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if Index > Native_Count (Send_Message (Target, TCM_Getitemcount, 0, 0)) then
         raise Backend_Error with "Invalid tab index";
      end if;
      Ignored := Silent_Message (Target, TCM_Setcursel, (if Index = No_Tab then No_Index else Word (Index - 1)), 0);
      if Tab_Selected (Target) /= Index then
         raise Backend_Error with "TCM_SETCURSEL failed";
      end if;
   end Set_Tab_Selection;

   procedure Insert_Tab (Target : HWND; Index : Natural; Text : String) is
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Entry_Data : aliased TC_Item := (Mask => TCIF_Text, Text => Buffer'Address, others => <>);
   begin
      if Send_Message (Target, TCM_Insertitem, Word (Index), SSE.To_Integer (Entry_Data'Address)) = No_Index then
         raise Backend_Error with "TCM_INSERTITEMW failed";
      end if;
   end Insert_Tab;

   procedure Arrange (Handle : Handle_Type);
   procedure Arrange_Tabs (Handle : Handle_Type) is
      P : constant Node := Get_Node (Handle);
      Selected : constant Tab_Selection := Tab_Selected (P.Native);
      Area : aliased Rect;
      Position : Natural := 0;
      Ignored : Word;
      Shown : C.int;
      pragma Unreferenced (Ignored, Shown);
   begin
      if Client_Rect (P.Native, Area'Access) = 0 then
         raise Backend_Error with "GetClientRect failed for tab bar";
      end if;
      Ignored := Send_Message (P.Native, TCM_Adjustrect, 0, SSE.To_Integer (Area'Address));
      for Child of Nodes loop
         if Child.Kind = Tab and then Child.Parent = Handle then
            Position := Position + 1;
            if Position /= Selected then Shown := Show_Window (Child.Native, SW_Hide); end if;
            if Move_Window (Child.Native, C.int (Area.Left), C.int (Area.Top),
                            C.int (C.long'Max (0, Area.Right - Area.Left)),
                            C.int (C.long'Max (0, Area.Bottom - Area.Top)), 0) = 0 then
               raise Backend_Error with "MoveWindow failed for tab page";
            end if;
            Arrange (Child.Handle);
            if Position = Selected then Shown := Show_Window (Child.Native, SW_Show); end if;
         end if;
      end loop;
   end Arrange_Tabs;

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

   function Expands (Item : Node; Vertical : Boolean) return Boolean is
     (if Vertical then Item.Expand_Vertical else Item.Expand_Horizontal);

   function Flexible (Item : Node; Vertical : Boolean) return Boolean is
     (if Item.Expansion_Set then Expands (Item, Vertical)
      else (Item.Kind = Panel and then Item.Expand) or else Item.Kind in Table | Tab_Bar);

   -- At this stage the layout uses simple logical-pixel measurements.
   -- Non-expanding panels derive their size from their actual content.
   function Preferred (Item : Node; Vertical : Boolean) return Natural is
      Count, Sum, Maximum, Value : Natural := 0;
      Pixels : constant Natural := (Item.Font_Size * 4 + 2) / 3;
      Caption_Width : Natural := 0;
      Minimum : constant Natural := (if Vertical then Item.Min_Height else Item.Min_Width);
   begin
      if Item.Kind in Panel | Window | Dialog | Tab then
         for Child of Nodes loop
            if Layout_Child (Child, Item.Handle) then
               Count := Count + 1;
               Value := Preferred (Child, Vertical);
               Sum := Sum + Value;
               Maximum := Natural'Max (Maximum, Value);
            end if;
         end loop;
         if Item.Orientation = Grid then
            Count := (if Vertical then (Count + Item.Columns - 1) / Item.Columns
                      else Natural'Min (Count, Item.Columns));
            Value := Count * Maximum + (if Count = 0 then 0 else Count - 1) * Item.Spacing;
         elsif Vertical = (Item.Orientation = NAT.GUI.Backend.Vertical) then
            Value := Sum + (if Count = 0 then 0 else Count - 1) * Item.Spacing;
         else
            Value := Maximum;
         end if;
         Value := Value + 2 * Item.Padding;
      elsif Item.Kind = Tab_Bar then
         for Child of Nodes loop
            if Child.Kind = Tab and then Child.Parent = Item.Handle then
               Maximum := Natural'Max (Maximum, Preferred (Child, Vertical));
            end if;
         end loop;
         Value := Natural'Max (100, Maximum) + (if Vertical then 32 else 8);
      else
         if not Vertical and then Item.Kind in Label | Button | Checkbox | Response_Button then
            Caption_Width := Natural (Text_Length (Item.Native)) * Natural'Max (7, Pixels * 3 / 5);
         end if;
         case Item.Kind is
            when Label =>
               Value := (if Vertical then Natural'Max (20, Pixels + 8) else Caption_Width + 8);
            when Text_Entry | Selector =>
               Value := (if Vertical then Natural'Max (30, Pixels + 12) else 150);
            when Button | Checkbox | Response_Button =>
               Value := (if Vertical then Natural'Max (32, Pixels + 12)
                         else Natural'Max (80, Caption_Width + 24));
               if Item.Icon_Bitmap /= System.Null_Address then
                  Value := (if Vertical then Natural'Max (Value, Item.Icon_Height + 8)
                            else Natural'Max (80, Caption_Width + Item.Icon_Width + 32));
               end if;
            when Table => Value := 160;
            when others => Value := 0;
         end case;
      end if;
      return Natural'Max (Minimum, Value);
   end Preferred;

   -- Only explicit minimum-size requests constrain the old layout. Propagate
   -- those requests through containers, including the space fixed siblings
   -- and equal grid cells need in order to satisfy the request.
   function Calculate_Minimum (Item : Node; Vertical : Boolean) return Natural is
      Explicit : constant Natural := (if Vertical then Item.Min_Height else Item.Min_Width);
      Count, Sum, Maximum, Child_Min, Extent : Natural := 0;
      Has_Minimum : Boolean := False;
      Along_Axis : constant Boolean := Vertical = (Item.Orientation = NAT.GUI.Backend.Vertical);
      Responses, Response_Extent : Natural := 0;
   begin
      if Item.Kind in Panel | Window | Dialog | Tab then
         for Child of Nodes loop
            if Layout_Child (Child, Item.Handle) then
               Count := Count + 1;
               Child_Min := Calculate_Minimum (Child, Vertical);
               Has_Minimum := Has_Minimum or else Child_Min /= 0;
               Maximum := Natural'Max (Maximum, Child_Min);
               if Along_Axis and then Item.Orientation /= Grid then
                  Sum := Sum + (if Flexible (Child, Vertical) and then not Child.Expansion_Set then Child_Min
                               else Natural'Max (Child_Min, Preferred (Child, Vertical)));
               end if;
            end if;
         end loop;
         if Has_Minimum then
            if Item.Orientation = Grid then
               Count := (if Vertical then (Count - 1) / Item.Columns + 1 else Item.Columns);
               Extent := Count * Maximum + (Count - 1) * Item.Spacing;
            elsif Along_Axis then
               Extent := Sum + (Count - 1) * Item.Spacing;
            else
               Extent := Maximum;
            end if;
            if Item.Kind = Dialog then
               for Child of Nodes loop
                  if Child.Parent = Item.Handle and then Child.Kind = Response_Button then
                     Responses := Responses + 1;
                     if Vertical then
                        Response_Extent := Natural'Max (Response_Extent, Preferred (Child, True));
                     else
                        Response_Extent := Response_Extent + Preferred (Child, False);
                     end if;
                  end if;
               end loop;
            end if;
            if Responses /= 0 then
               if Vertical then
                  Extent := Extent + Response_Extent + 8;
               else
                  Extent := Natural'Max (Extent, Response_Extent + (Responses - 1) * 8);
               end if;
            end if;
            Extent := Extent + 2 * Item.Padding;
         end if;
      elsif Item.Kind = Tab_Bar then
         for Child of Nodes loop
            if Child.Kind = Tab and then Child.Parent = Item.Handle then
               Maximum := Natural'Max (Maximum, Calculate_Minimum (Child, Vertical));
            end if;
         end loop;
         if Maximum /= 0 then
            Extent := Maximum + (if Vertical then 32 else 8);
         end if;
      end if;
      return Natural'Max (Explicit, Extent);
   end Calculate_Minimum;

   function Required_Minimum (Item : Node; Vertical : Boolean) return Natural is
   begin
      for Candidate of Nodes loop
         if (if Vertical then Candidate.Min_Height else Candidate.Min_Width) /= 0 then
            return Calculate_Minimum (Item, Vertical);
         end if;
      end loop;
      return 0;
   end Required_Minimum;

   function Flex_Base (Item : Node; Vertical : Boolean) return Natural is
      Minimum : constant Natural := Required_Minimum (Item, Vertical);
   begin
      return (if Item.Expansion_Set then Natural'Max (Minimum, Preferred (Item, Vertical))
              else Minimum);
   end Flex_Base;

   function Layout_Root (Handle : Handle_Type) return Handle_Type is
      I : Natural := Find (Handle);
   begin
      while I /= 0 loop
         if Nodes (I).Kind in Window | Dialog then return Nodes (I).Handle; end if;
         I := Find (Nodes (I).Parent);
      end loop;
      return No_Handle;
   end Layout_Root;

   -- Convert requested client dimensions to native tracking dimensions,
   -- including the frame, title and native menu bar.
   function Tracking_Minimum (Item : Node) return Native_Point is
      W : constant Natural := Required_Minimum (Item, False);
      H : constant Natural := Required_Minimum (Item, True);
      Area : aliased Rect := (0, 0, C.long (W), C.long (H));
   begin
      if W = 0 and H = 0 then return (0, 0); end if;
      if Adjust_Window_Rect (Area'Access, Window_Style (Item.Native, -16),
                             C.int (Boolean'Pos (Native_Get_Menu (Item.Native) /= System.Null_Address)),
                             Window_Style (Item.Native, -20)) = 0
      then
         raise Backend_Error with "AdjustWindowRectEx failed";
      end if;
      return ((if W = 0 then 0 else Area.Right - Area.Left),
              (if H = 0 then 0 else Area.Bottom - Area.Top));
   end Tracking_Minimum;

   -- Grow a normal frame when a request exceeds its current client size.
   -- Never shrink it, move it, activate it, or reveal a hidden frame.
   -- Interactive resizing is independently constrained by WM_GETMINMAXINFO.
   procedure Ensure_Minimum_Size (Handle : Handle_Type) is
      Item : constant Node := Get_Node (Handle);
      W : constant Natural := Required_Minimum (Item, False);
      H : constant Natural := Required_Minimum (Item, True);
      Client, Outer : aliased Rect;
      Extra_W, Extra_H : C.long;
   begin
      if Item.Kind not in Window | Dialog or else (W = 0 and H = 0)
        or else Is_Iconic (Item.Native) /= 0 or else Is_Zoomed (Item.Native) /= 0 then
         return;
      end if;
      if Client_Rect (Item.Native, Client'Access) = 0
        or else Window_Rect (Item.Native, Outer'Access) = 0 then
         raise Backend_Error with "Win32 minimum-size geometry unavailable";
      end if;
      Extra_W := C.long'Max (0, C.long (W) - (Client.Right - Client.Left));
      Extra_H := C.long'Max (0, C.long (H) - (Client.Bottom - Client.Top));
      if Extra_W /= 0 or else Extra_H /= 0 then
         if Set_Window_Pos (Item.Native, System.Null_Address, 0, 0,
            C.int (Outer.Right - Outer.Left + Extra_W),
            C.int (Outer.Bottom - Outer.Top + Extra_H),
            SWP_Nomove or SWP_Nozorder or SWP_Noactivate
              or (if Is_Updating (Handle) then SWP_Noredraw else 0)) = 0
         then
            raise Backend_Error with "SetWindowPos minimum size failed";
         end if;
         Check_Callback;
      end if;
   end Ensure_Minimum_Size;

   procedure Arrange (Handle : Handle_Type) is
      P : constant Node := Get_Node (Handle);
      Area : aliased Rect;
      Count, Flex_Count, Fixed, Flex_Minimum, Remaining, Position : Integer := 0;
      W, H, Size, Available, Rows, Index, Cell_W, Cell_H : Integer;
      Grid_Min_W, Grid_Min_H : Natural := 0;
      Vertical : constant Boolean := P.Orientation = NAT.GUI.Backend.Vertical;
      Response_Height, Response_Width, Response_Count : Natural := 0;
      Response_Gap : constant Natural := 8;
      Response_X, Response_Y : Integer;

      procedure Place (Child : Node; X, Y, Width, Height : Integer) is
         Actual_W : constant Integer :=
           (if Child.Expansion_Set and then not Child.Expand_Horizontal
            then Natural'Max (Preferred (Child, False), Required_Minimum (Child, False))
            elsif Child.Expansion_Set then Integer'Max (Width, Flex_Base (Child, False))
            else Width);
         Actual_H : constant Integer :=
           (if Child.Expansion_Set and then not Child.Expand_Vertical
            then Natural'Max (Preferred (Child, True), Required_Minimum (Child, True))
            elsif Child.Expansion_Set then Integer'Max (Height, Flex_Base (Child, True))
            else Height);
      begin
         -- MoveWindow(..., TRUE) calls UpdateWindow synchronously for each
         -- widget. Move without painting; the outer operation invalidates once.
         if Move_Window (Child.Native, C.int (X), C.int (Y), C.int (Actual_W),
            (if Child.Kind = Selector then Selector_Height (Child.Native) else C.int (Actual_H)), 0) = 0
         then
            raise Backend_Error with "MoveWindow failed:" & C.unsigned'Image (Last_Error);
         end if;
         if Child.Kind in Panel | Tab_Bar then Arrange (Child.Handle); end if;
      end Place;
   begin
      if P.Kind = Tab_Bar then
         Arrange_Tabs (Handle);
         return;
      end if;
      if P.Kind not in Window | Panel | Dialog | Tab then return; end if;
      if Client_Rect (P.Native, Area'Access) = 0 then raise Backend_Error with "GetClientRect failed"; end if;
      W := Integer'Max (0, Integer (Area.Right - Area.Left) - 2 * P.Padding);
      H := Integer'Max (0, Integer (Area.Bottom - Area.Top) - 2 * P.Padding);
      -- Dialog response buttons occupy a separate bottom row, independent
      -- of the configured content layout and child creation order.
      if P.Kind = Dialog then
         for Child of Nodes loop
            if Child.Parent = Handle and then Child.Kind = Response_Button then
               Response_Count := Response_Count + 1;
               Response_Height := Natural'Max (Response_Height, Preferred (Child, True));
               Response_Width := Response_Width + Preferred (Child, False);
            end if;
         end loop;
         if Response_Count /= 0 then
            Response_Width := Response_Width + (Response_Count - 1) * Response_Gap;
            Response_X := P.Padding + Integer'Max (0, W - Response_Width);
            Response_Y := P.Padding + Integer'Max (0, H - Response_Height);
            for Child of Nodes loop
               if Child.Parent = Handle and then Child.Kind = Response_Button then
                  Size := Preferred (Child, False);
                  Place (Child, Response_X, Response_Y, Size, Response_Height);
                  Response_X := Response_X + Size + Response_Gap;
               end if;
            end loop;
            H := Integer'Max (0, H - Response_Height - Response_Gap);
         end if;
      end if;
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            Count := Count + 1;
            if P.Orientation = Grid then
               Grid_Min_W := Natural'Max (Grid_Min_W, Flex_Base (Child, False));
               Grid_Min_H := Natural'Max (Grid_Min_H, Flex_Base (Child, True));
            elsif Flexible (Child, Vertical) then
               Flex_Count := Flex_Count + 1;
               Flex_Minimum := Flex_Minimum + Flex_Base (Child, Vertical);
            else
               Fixed := Fixed + Natural'Max (Preferred (Child, Vertical),
                                             Required_Minimum (Child, Vertical));
            end if;
         end if;
      end loop;
      if Count = 0 then return; end if;
      if P.Orientation = Grid then
         Rows := (Count - 1) / P.Columns + 1;
         Cell_W := Integer'Max (Grid_Min_W,
                               Integer'Max (0, W - (P.Columns - 1) * P.Spacing) / P.Columns);
         Cell_H := Integer'Max (Grid_Min_H,
                               Integer'Max (0, H - (Rows - 1) * P.Spacing) / Rows);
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
      Remaining := Integer'Max (0, Available - Fixed - Flex_Minimum - (Count - 1) * P.Spacing);
      Position := P.Padding;
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            if Flexible (Child, Vertical) then
               Size := Remaining / Flex_Count;
               Remaining := Remaining - Size;
               Flex_Count := Flex_Count - 1;
               Size := Size + Flex_Base (Child, Vertical);
            else
               Size := Natural'Max (Preferred (Child, Vertical), Required_Minimum (Child, Vertical));
            end if;
            if Vertical then
               Place (Child, P.Padding, Position, Natural'Max (W, Required_Minimum (Child, False)), Size);
            else
               Place (Child, Position, P.Padding, Size, Natural'Max (H, Required_Minimum (Child, True)));
            end if;
            Position := Position + Size + P.Spacing;
         end if;
      end loop;
   end Arrange;

   procedure Paint_Icon (Item : Node; DC : System.Address; X, Y : C.long;
                         Width, Height : C.int) is
      Mem : constant System.Address := Create_Memory_DC (DC);
      Previous : System.Address;
      Restored : System.Address;
      pragma Unreferenced (Restored);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Mem = System.Null_Address then return; end if;
      Previous := Select_GDI_Object (Mem, Item.Icon_Bitmap);
      if Previous /= System.Null_Address and then Previous /= SSE.To_Address (Word'Last) then
         Ignored := Blend (DC, C.int (X), C.int (Y), Width, Height, Mem, 0, 0,
                           C.int (Item.Icon_Width), C.int (Item.Icon_Height), (0, 0, 255, 1));
         Restored := Select_GDI_Object (Mem, Previous);
      end if;
      Ignored := Delete_DC (Mem);
   end Paint_Icon;

   -- BUTTON still owns hit testing, capture, focus and BN_CLICKED. Only its
   -- paint request is handled here for explicitly styled or image buttons.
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
        or (if Item.Icon_Bitmap /= System.Null_Address then 0
            else (case Item.Alignment is when Left => 0, when Center => DT_Center, when Right => 2));
      Extent : aliased Native_Point := (0, 0);
      Icon_W, Icon_H, Group_W, Icon_X, Icon_Y : C.long;
      Copied : C.int;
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
      Copied := Read_Window_Text (Item.Native, Buffer'Address, C.int (Buffer'Length));
      Text_Area.Left := Text_Area.Left + (if Item.Alignment = Left then 12 else 4);
      Text_Area.Right := C.long'Max (Text_Area.Left, Text_Area.Right - 4);
      if Pressed then
         Text_Area.Left := Text_Area.Left + 1;
         Text_Area.Top := Text_Area.Top + 1;
      end if;
      if Item.Icon_Bitmap /= System.Null_Address then
         Icon_W := C.long'Min (C.long (Item.Icon_Width),
                               C.long'Max (0, Text_Area.Right - Text_Area.Left));
         Icon_H := C.long'Min (C.long (Item.Icon_Height),
                               C.long'Max (0, Text_Area.Bottom - Text_Area.Top - 4));
         if Icon_W > 0 and then Icon_H > 0 then
            if Copied > 0 then Ignored := Text_Extent (DC, Buffer'Address, Copied, Extent'Access); end if;
            Group_W := C.long'Min (Text_Area.Right - Text_Area.Left,
                                    Icon_W + (if Copied > 0 then 8 + Extent.X else 0));
            Icon_X := (case Item.Alignment is
                         when Left => Text_Area.Left,
                         when Center => Text_Area.Left +
                           (Text_Area.Right - Text_Area.Left - Group_W) / 2,
                         when Right => Text_Area.Right - Group_W);
            Icon_Y := Text_Area.Top + (Text_Area.Bottom - Text_Area.Top - Icon_H) / 2;
            Paint_Icon (Item, DC, Icon_X, Icon_Y, C.int (Icon_W), C.int (Icon_H));
            Text_Area.Left := C.long'Min (Text_Area.Right, Icon_X + Icon_W + 8);
         end if;
      end if;
      Ignored := Draw_Text (DC, Buffer'Address, -1, Text_Area'Access, Format);
      if (Request.State and ODS_Focus) /= 0 and then (Request.State and ODS_Nofocusrect) = 0
        and then (Send_Message (Item.Native, WM_Queryuistate, 0, 0) and UISF_Hidefocus) = 0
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

   procedure Finish_Custom_Modal (Result : Dialog_Result_Type) is
   begin
      if Active_Dialog /= No_Handle and then not Modal_Done then
         Modal_Result := Result;
         Modal_Done := True;
      end if;
   end Finish_Custom_Modal;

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
         when DM_Getdefid =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind = Dialog then
               for Child of Nodes loop
                  if Child.Parent = Nodes (I).Handle and then Child.Kind = Response_Button
                    and then Child.Response = Accepted then
                     return DC_Hasdefid;
                  end if;
               end loop;
               return 0;
            end if;
         when DM_Setdefid =>
            -- Keep the first Accept button as the default response. Native
            -- dialog navigation can still activate a focused push button.
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind = Dialog then return 1; end if;
         when WM_Getminmaxinfo =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind in Window | Dialog and then L_Param /= 0 then
               declare
                  Limits : constant Min_Max_Access.Object_Pointer :=
                    Min_Max_Access.To_Pointer (SSE.To_Address (L_Param));
                  Minimum : constant Native_Point := Tracking_Minimum (Nodes (I));
               begin
                  if Limits /= null and then (Minimum.X > 0 or else Minimum.Y > 0) then
                     if Minimum.X > 0 then
                        Limits.Min_Track_Size.X := C.long'Max (Limits.Min_Track_Size.X, Minimum.X);
                        Limits.Max_Track_Size.X := C.long'Max (Limits.Max_Track_Size.X, Limits.Min_Track_Size.X);
                     end if;
                     if Minimum.Y > 0 then
                        Limits.Min_Track_Size.Y := C.long'Max (Limits.Min_Track_Size.Y, Minimum.Y);
                        Limits.Max_Track_Size.Y := C.long'Max (Limits.Max_Track_Size.Y, Limits.Min_Track_Size.Y);
                     end if;
                     return 0;
                  end if;
               end;
            end if;
         when WM_Size =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind in Window | Dialog and then Nodes (I).Update_Depth = 0 then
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
            if (Running or else Active_Dialog /= No_Handle)
              and then not Stop_Requested and then not Modal_Done and then not Silent then
               Notification := (W_Param / 16#1_0000#) and 16#FFFF#;
               I := Find_Native (SSE.To_Address (L_Param));
               if I /= 0 and then Nodes (I).Kind = Response_Button
                 and then Active_Dialog /= No_Handle and then Nodes (I).Parent = Active_Dialog
                 and then Notification = BN_Clicked
               then
                  Finish_Custom_Modal (Nodes (I).Response);
               elsif L_Param = 0 and then Active_Dialog /= No_Handle
                 and then Get_Node (Active_Dialog).Native = Target
                 and then (W_Param and 16#FFFF#) = 2 -- IDCANCEL (Escape)
               then
                  Finish_Custom_Modal (Cancelled);
               elsif L_Param = 0 and then Active_Dialog /= No_Handle
                 and then Get_Node (Active_Dialog).Native = Target
                 and then (W_Param and 16#FFFF#) = 1 -- IDOK (Enter)
               then
                  for Child of Nodes loop
                     if Child.Parent = Active_Dialog and then Child.Kind = Response_Button
                       and then Child.Response = Accepted then
                        Finish_Custom_Modal (Accepted);
                        exit;
                     end if;
                  end loop;
               elsif L_Param = 0 and then Notification = 0 then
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
            -- Painting is independent of queued input and silent setters.
            if L_Param /= 0 then
               declare
                  Header : constant Notify_Header :=
                    Header_Access.To_Pointer (SSE.To_Address (L_Param)).all;
               begin
                  if Header.Code = NM_Customdraw then
                     I := Find_Native (Header.Source);
                     if I /= 0 and then Nodes (I).Kind = Table then
                        declare
                           Data : constant List_Draw_Access.Object_Pointer :=
                             List_Draw_Access.To_Pointer (SSE.To_Address (L_Param));
                        begin
                           if Data.Draw.Stage = CDDS_Prepaint then
                              return CDRF_Notifyitemdraw;
                           elsif Data.Draw.Stage = CDDS_Itemprepaint
                             and then Data.Draw.Item_Param /= 0
                             and then (Data.Draw.Item_State and CDIS_Selected) = 0
                           then
                              -- Zero is the native default; other values encode RGB + 1.
                              Data.Background_Color := C.unsigned (Data.Draw.Item_Param - 1);
                              return CDRF_Newfont;
                           end if;
                        end;
                     end if;
                     return 0;
                  end if;
               end;
            end if;
            if (Running or else Active_Dialog /= No_Handle) and then not Stop_Requested
              and then not Modal_Done and then not Silent and then L_Param /= 0 then
               declare
                  Header : constant Notify_Header :=
                    Header_Access.To_Pointer (SSE.To_Address (L_Param)).all;
               begin
                  I := Find_Native (Header.Source);
                  if I /= 0 and then Nodes (I).Kind = Tab_Bar and then Header.Code = TCN_Selchange then
                     Arrange_Tabs (Nodes (I).Handle);
                     if Nodes (I).Event /= No_Event then Events.Append (Nodes (I).Event); end if;
                  elsif I /= 0 and then Nodes (I).Kind = Table then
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
                     elsif Header.Code = LVN_Columnclick then
                        declare
                           Change : constant List_Notification := List_Access.To_Pointer (SSE.To_Address (L_Param)).all;
                        begin
                           if Change.Subitem >= 0 and then Natural (Change.Subitem) < Natural (Nodes (I).Column_Events.Length) then
                              declare
                                 E : constant Event_Id := Nodes (I).Column_Events.Element (Positive (Change.Subitem + 1));
                              begin
                                 if E /= No_Event then Events.Append (E); end if;
                              end;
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
            if I /= 0 and then Nodes (I).Kind = Dialog then
               if Nodes (I).Handle = Active_Dialog then Finish_Custom_Modal (Cancelled); end if;
               return 0;
            elsif I /= 0 and then Nodes (I).Kind = Window then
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
         if not Failed then
            Failed := True;
            Ada.Exceptions.Save_Occurrence (Pending, E);
         end if;
         return 0;
   end Window_Proc;

   procedure Ensure_Class is
      Item : aliased Window_Class;
      Controls : aliased Common_Controls := (Size => 8, Classes => 9); -- ICC_LISTVIEW_CLASSES | ICC_TAB_CLASSES
   begin
      if Registered then return; end if;
      if Init_Controls (Controls'Access) = 0 then raise Backend_Error with "InitCommonControlsEx failed"; end if;
      Instance := Module_Handle (System.Null_Address);
      if Instance = System.Null_Address then
         raise Backend_Error with "Cannot get Windows module handle";
      end if;
      Item := (Style => 0, Proc => Window_Proc'Access,
               Class_Extra => 0, Window_Extra => 0, Instance => Instance,
               Icon => System.Null_Address,
               Cursor => Load_Cursor (System.Null_Address, SSE.To_Address (32512)),
               Background => SSE.To_Address (6), -- COLOR_WINDOW + 1
               Menu_Name => System.Null_Address, Class_Name => Class_Name'Address);
      if Register_Class (Item'Access) = 0 then
         raise Backend_Error with "RegisterClassW failed:" & C.unsigned'Image (Last_Error);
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
            if Native = System.Null_Address then raise Backend_Error with "CreateMenu failed"; end if;
            Attached := Native_Set_Menu (P.Native, Native) /= 0;
         when Menu =>
            Position := Native_Menu_Count (P.Native);
            if Position < 0 then raise Backend_Error with "GetMenuItemCount failed"; end if;
            Native := Native_Create_Popup;
            if Native = System.Null_Address then raise Backend_Error with "CreatePopupMenu failed"; end if;
            Attached := Native_Append_Menu (P.Native, MF_Popup, SSE.To_Integer (Native), Buffer'Address) /= 0;
         when Menu_Item =>
            if Next_Menu_Command = 65_534 then raise Backend_Error with "Win32 menu command IDs exhausted"; end if;
            Next_Menu_Command := Next_Menu_Command + 1;
            Command := Next_Menu_Command;
            Attached := Native_Append_Menu (P.Native, 0, Command, Buffer'Address) /= 0;
         when others => raise Backend_Error;
      end case;
      if not Attached then raise Backend_Error with "Win32 menu attachment failed"; end if;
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
               raise Backend_Error with "SetMenu failed";
            end if;
            if Native_Destroy_Menu (Item.Native) = 0 then
               Ignored := Native_Set_Menu (P.Native, Item.Native);
               raise Backend_Error with "DestroyMenu failed";
            end if;
         when Menu =>
            Count := Native_Menu_Count (P.Native);
            if Count < 0 then raise Backend_Error with "GetMenuItemCount failed"; end if;
            for Position in 0 .. Count - 1 loop
               if Native_Submenu (P.Native, Position) = Item.Native then
                  Removed := Native_Delete_Menu (P.Native, C.unsigned (Position), MF_Byposition) /= 0;
                  exit;
               end if;
            end loop;
            if not Removed then raise Backend_Error with "DeleteMenu submenu failed"; end if;
         when Menu_Item =>
            if Native_Delete_Menu (P.Native, C.unsigned (Item.Menu_Command), 0) = 0 then
               raise Backend_Error with "DeleteMenu item failed";
            end if;
         when others => raise Backend_Error;
      end case;
      Redraw_Menu (Item.Parent);
   end Destroy_Menu_Node;

   function New_Font (Size : Positive; Weight : Font_Weight_Type) return System.Address is
      Face : aliased constant C.wchar_array := C.To_C (Wide_String'("Segoe UI"));
      Font : constant System.Address :=
        Create_Font (-C.int ((Size * 4 + 2) / 3), 0, 0, 0,
                     (if Weight = Bold then 700 else 400),
                     0, 0, 0, 1, 0, 0, 0, 0, Face'Address);
   begin
      if Font = System.Null_Address then raise Backend_Error with "CreateFontW failed"; end if;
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

   function Create_Widget (Driver : in out Native_State; Kind : Kind_Type;
                    Parent : Handle_Type; Text : String;
                    Width, Height : Natural; Event, Activate_Event : Event_Id;
                    Checked : Boolean := False; Expand : Boolean := True;
                    Response : Dialog_Result_Type := Cancelled) return Object_Handle is
      pragma Unreferenced (Driver);
      Native : HWND := System.Null_Address;
      Font : System.Address := System.Null_Address;
      Parent_Window : HWND := System.Null_Address;
      Text_Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Class_Buffer : aliased constant C.wchar_array := C.To_C
        (Wide_String'(case Kind is
           when Button | Checkbox | Response_Button => "BUTTON", when Label => "STATIC",
           when Text_Entry => "EDIT", when Selector => "COMBOBOX",
           when Table => "SysListView32", when Tab_Bar => "SysTabControl32",
           when others => "NAT.Win32"));
      Style : C.unsigned := WS_Child or WS_Visible;
      Extended_Style : C.unsigned := 0;
      X, Y : C.int := 0;
      W, H : C.int := 100;
      Ignored : Word;
      Cleanup : C.int;
      pragma Unreferenced (Ignored, Cleanup);
      Previous_Silent : constant Boolean := Silent;
      Id : Handle_Type := No_Handle;
      P : Node;
      Tab_Inserted : Boolean := False;
      Tab_Index_Native : Natural := 0;
      Previous_Selection : Tab_Selection := No_Tab;
      Control_Id : System.Address := System.Null_Address;
   begin
      if Next_Handle = Handle_Type'Last then raise Backend_Error with "Win32 handle exhausted"; end if;
      if Kind = Menu_Bar then
         for Child of Nodes loop
            if Child.Kind = Menu_Bar and then Child.Parent = Parent then
               raise Backend_Error with "Window already has a menu bar";
            end if;
         end loop;
      end if;
      if Kind in Menu_Bar | Menu | Menu_Item then
         return Create_Menu_Node (Kind, Parent, Text, Activate_Event);
      end if;
      Nodes.Reserve_Capacity (Nodes.Length + 1);
      if Kind = Application then
         if not Nodes.Is_Empty then raise Backend_Error with "Application already exists"; end if;
         Ensure_Class;
         Events.Clear;
         Failed := False;
      else
         P := Get_Node (Parent);
         if Kind = Window then
            Style := WS_Overlapped or WS_Clipchildren;
            X := C.int'First; Y := C.int'First;
            W := C.int (Width); H := C.int (Height);
         elsif Kind = Dialog then
            Parent_Window := P.Native;
            Style := WS_Popup or WS_Caption or WS_Sysmenu or WS_Thickframe or WS_Clipchildren;
            Extended_Style := WS_Ex_Dlgmodalframe or WS_Ex_Controlparent;
            W := C.int (Width); H := C.int (Height);
         elsif Kind in Panel | Label | Button | Text_Entry | Checkbox | Selector | Table | Tab_Bar | Tab | Response_Button then
            Parent_Window := P.Native;
            case Kind is
               when Panel =>
                  Style := Style or WS_Clipchildren;
                  Extended_Style := WS_Ex_Controlparent;
               when Tab_Bar =>
                  Style := Style or WS_Clipchildren or WS_Tabstop;
                  Extended_Style := WS_Ex_Controlparent;
               when Tab =>
                  Style := WS_Child or WS_Clipchildren or WS_Clipsiblings;
                  Extended_Style := WS_Ex_Controlparent;
                  Tab_Index_Native := Native_Count (Send_Message (P.Native, TCM_Getitemcount, 0, 0));
                  Previous_Selection := Tab_Selected (P.Native);
               when Response_Button =>
                  Style := Style or WS_Tabstop;
                  -- Give the first Accept button IDOK so Enter works; other
                  -- response buttons are identified by their HWND.
                  if Response = Accepted then
                     Control_Id := SSE.To_Address (1);
                     for Child of Nodes loop
                        if Child.Parent = Parent and then Child.Kind = Response_Button
                          and then Child.Response = Accepted then
                           Control_Id := System.Null_Address;
                           exit;
                        end if;
                     end loop;
                     if Control_Id /= System.Null_Address then
                        Style := Style or BS_Defpushbutton;
                     end if;
                  end if;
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
            raise Backend_Error with "Invalid Win32 widget kind";
         end if;
         Silent := True;
         Native := Create_Window (Extended_Style, Class_Buffer'Address, Text_Buffer'Address,
                                  Style, X, Y, W, H, Parent_Window, Control_Id,
                                  Instance, System.Null_Address);
         Silent := Previous_Silent;
         if Native = System.Null_Address then
            raise Backend_Error with "CreateWindowExW failed:" & C.unsigned'Image (Last_Error);
         end if;
         if Kind in Label | Button | Text_Entry | Checkbox | Selector | Table | Tab_Bar | Response_Button then
            Font := New_Font (10, Normal);
            Set_Control_Font (Native, Kind, Font, Repaint => not Is_Updating (Parent));
         end if;
         if Kind = Checkbox then
            Ignored := Send_Message (Native, BM_Setcheck, (if Checked then 1 else 0), 0);
         elsif Kind = Table then
            Ignored := Send_Message (Native, LVM_Setextendedstyle,
               LVS_EX_Fullrowselect or LVS_EX_Doublebuffer,
               LVS_EX_Fullrowselect or LVS_EX_Doublebuffer);
         end if;
         if Kind = Tab then
            Insert_Tab (P.Native, Tab_Index_Native, Text);
            Tab_Inserted := True;
            Set_Tab_Selection (P.Native, (if Previous_Selection = No_Tab then 1 else Previous_Selection));
         end if;
         Check_Callback;
      end if;
      Next_Handle := Next_Handle + 1;
      Id := Next_Handle;
      Nodes.Append (Node'(Handle => Id, Parent => Parent, Kind => Kind,
                          Native => Native, Event => Event, Activation => Activate_Event,
                          Response => Response,
                          Page_Title => (if Kind = Tab then Ada.Strings.Unbounded.To_Unbounded_String (Text)
                                         else Ada.Strings.Unbounded.Null_Unbounded_String),
                          Expand => Expand, Font => Font,
                          Alignment => (if Kind = Label then Left else Center),
                          Padding => (if Kind = Window then 0 else 4),
                          Spacing => (if Kind = Window then 0 else 4), others => <>));
      if Kind = Tab then
         Arrange_Tabs (Parent);
         Check_Callback;
      end if;
      return Id;
   exception
      when others =>
         Silent := Previous_Silent;
         if Id /= No_Handle and then Find (Id) /= 0 then Nodes.Delete (Find (Id)); end if;
         if Tab_Inserted then
            Ignored := Send_Message (P.Native, TCM_Deleteitem, Word (Tab_Index_Native), 0);
            Ignored := Send_Message (P.Native, TCM_Setcursel,
                                     (if Previous_Selection = No_Tab then No_Index else Word (Previous_Selection - 1)), 0);
         end if;
         if Native /= System.Null_Address then Cleanup := Destroy_Window (Native); end if;
         if Font /= System.Null_Address then Cleanup := Delete_GDI_Object (Font); end if;
         raise;
   end Create_Widget;

   procedure Local_Object_Destroy (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      Tab_Index_Old : Tab_Index;
      Old_Selection, New_Selection : Tab_Selection;
      Bar : HWND;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind = Application then
         if Running or else Modal_Active then raise Backend_Error with "Win32 application is running"; end if;
         Events.Clear;
      elsif Item.Kind in Menu_Bar | Menu | Menu_Item then
         Destroy_Menu_Node (Item);
      elsif Item.Kind = Tab then
         Bar := Get_Node (Item.Parent).Native;
         Tab_Index_Old := Tab_Position (Item);
         Old_Selection := Tab_Selected (Bar);
         if Send_Message (Bar, TCM_Deleteitem, Word (Tab_Index_Old - 1), 0) = 0 then
            raise Backend_Error with "TCM_DELETEITEM failed";
         end if;
         if Destroy_Window (Item.Native) = 0 then
            Insert_Tab (Bar, Tab_Index_Old - 1, Ada.Strings.Unbounded.To_String (Item.Page_Title));
            Set_Tab_Selection (Bar, Old_Selection);
            raise Backend_Error with "DestroyWindow failed for tab page";
         end if;
         New_Selection :=
           (if Old_Selection > Tab_Index_Old then Old_Selection - 1
            elsif Old_Selection = Tab_Index_Old then
              Natural'Min (Old_Selection, Native_Count (Send_Message (Bar, TCM_Getitemcount, 0, 0)))
            else Old_Selection);
      else
         if Item.Kind = Dialog and then Active_Dialog = Handle then
            raise Backend_Error with "Cannot destroy active modal dialog";
         end if;
         -- The core destroys descendants before the owner. Never retain a
         -- redraw suspension on a destroyed (or retryable) native window.
         if Item.Kind = Window then Resume_Update (Handle, Repaint => False); end if;
         if Destroy_Window (Item.Native) = 0 then
            if Item.Kind = Window and then Item.Update_Depth /= 0 then
               Redraw_Contents (Handle);
            end if;
            raise Backend_Error with "DestroyWindow failed";
         end if;
      end if;
      if Item.Brush /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Brush); end if;
      if Item.Font /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Font); end if;
      if Item.Icon_Bitmap /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Icon_Bitmap); end if;
      Nodes.Delete (I);
      if Item.Kind = Dialog then
         -- DestroyWindow already released the owned response HWNDs. Free
         -- their independent GDI resources only after native destruction.
         for J in reverse 1 .. Natural (Nodes.Length) loop
            if Nodes (J).Parent = Handle and then Nodes (J).Kind = Response_Button then
               if Nodes (J).Font /= System.Null_Address then Ignored := Delete_GDI_Object (Nodes (J).Font); end if;
               if Nodes (J).Brush /= System.Null_Address then Ignored := Delete_GDI_Object (Nodes (J).Brush); end if;
               Nodes.Delete (J);
            end if;
         end loop;
      elsif Item.Kind = Tab then
         -- The page has already been released. Native selection/layout
         -- refresh must not make Object_Destroy report a retryable failure.
         declare
            Result : constant Word := Send_Message (Bar, TCM_Setcursel,
              (if New_Selection = No_Tab then No_Index else Word (New_Selection - 1)), 0);
            pragma Unreferenced (Result);
         begin
            Arrange_Tabs (Item.Parent);
         exception
            when Backend_Error => null;
         end;
      end if;
   end Local_Object_Destroy;

   procedure Local_Widget_Show (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Native = System.Null_Address then raise Backend_Error; end if;
      if Item.Kind = Tab then
         Arrange_Tabs (Item.Parent);
         Check_Callback;
         return;
      end if;
      if Item.Kind = Window and then Active_Dialog /= No_Handle and then Is_Window_Enabled (Item.Native) /= 0 then
         Nodes (Find (Handle)).Modal_Disabled := True;
         Ignored := Enable_Window (Item.Native, 0);
      end if;
      if Is_Updating (Handle) then
         -- The final layout runs on the whole frame when the outer batch
         -- ends. Showing the frozen frame here would defeat WM_SETREDRAW.
         if Item.Kind /= Window and then (Window_Style (Item.Native, -16) and WS_Visible) = 0 then
            Ignored := Show_Window (Item.Native, SW_Show);
         end if;
      else
         if Item.Kind in Window | Dialog then Ensure_Minimum_Size (Handle); end if;
         Arrange (Handle);
         Ignored := Show_Window (Item.Native, SW_Show);
         Redraw_Contents (Handle);
      end if;
      Check_Callback;
   end Local_Widget_Show;

   procedure Local_Window_Begin_Update (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if Item.Kind /= Window then raise Backend_Error; end if;
      if Item.Update_Depth = Natural'Last then raise Backend_Error with "Update depth exhausted"; end if;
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
   end Local_Window_Begin_Update;

   procedure Local_Window_End_Update (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
   begin
      if Item.Kind /= Window then raise Backend_Error; end if;
      if Item.Update_Depth = 0 then return; end if;
      if Item.Update_Depth > 1 then
         Nodes (I).Update_Depth := Item.Update_Depth - 1;
         return;
      end if;
      -- Keep the frame frozen throughout the final, non-painting layout.
      begin
         Ensure_Minimum_Size (Handle);
         Arrange (Handle);
         Check_Callback;
      exception
         when others =>
            Resume_Update (Handle, Repaint => True);
            raise;
      end;
      Resume_Update (Handle, Repaint => True);
      Check_Callback;
   end Local_Window_End_Update;

   procedure Local_Application_Run (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Message : aliased Native_Message;
      Status : C.int;
      Event : Event_Id;
   begin
      if Running or else Modal_Active or else Item.Kind /= Application then
         raise Backend_Error with "Nested or invalid application loop";
      end if;
      Running := True;
      Stop_Requested := False;
      begin
         Check_Callback;
         while not Stop_Requested and then Any_Visible_Window loop
            while not Stop_Requested and then not Events.Is_Empty loop
               Event := Events.First_Element;
               Events.Delete_First;
               if Emit_Event /= null then Emit_Event.all (Event); end if;
               Check_Callback;
            end loop;
            exit when Stop_Requested or else not Any_Visible_Window;
            Status := Get_Message (Message'Access, System.Null_Address, 0, 0);
            if Status < 0 then
               raise Backend_Error with "GetMessageW failed:" & C.unsigned'Image (Last_Error);
            end if;
            exit when Status = 0;
            Dispatch_Queued_Message (Message'Access);
            Check_Callback;
         end loop;
         Events.Clear;
         Running := False;
         Stop_Requested := False;
      exception
         when others =>
            Events.Clear;
            Running := False;
            Stop_Requested := False;
            raise;
      end;
   end Local_Application_Run;

   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Get_Node (Handle).Kind /= Application then raise Backend_Error; end if;
      if Running then
         Stop_Requested := True;
         Events.Clear;
         Finish_Custom_Modal (Cancelled);
      end if;
   end Local_Application_Stop;

   procedure Local_Container_Set_Layout (Driver : in out Native_State; Handle : Handle_Type;
      Mode : Layout_Type; Padding, Spacing, Columns : Natural) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise Backend_Error; end if;
      if Nodes (I).Kind not in Window | Panel | Dialog | Tab then raise Backend_Error; end if;
      for Child of Nodes loop
         if Layout_Child (Child, Handle) then
            raise Backend_Error with "Set layout before creating content children";
         end if;
      end loop;

      Nodes (I).Columns := Positive'Max (1, Columns);
      Nodes (I).Orientation := Mode;
      Nodes (I).Padding := Padding;
      Nodes (I).Spacing := Spacing;
   end Local_Container_Set_Layout;

   procedure Local_Set_Text (Driver : in out Native_State; Handle : Handle_Type;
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
      if Status = 0 then raise Backend_Error with "SetWindowTextW failed"; end if;
      Check_Callback;
   exception
      when others =>
         Silent := Previous_Silent;
         raise;
   end Local_Set_Text;

   function Local_Get_Text (Driver : in out Native_State; Handle : Handle_Type)
      return String is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Length : constant C.int := Text_Length (Item.Native);
      Buffer : aliased C.wchar_array (0 .. C.size_t (Length)) :=
        (others => C.wide_nul);
      Copied : C.int;
   begin
      Copied := Read_Window_Text (Item.Native, Buffer'Address, Length + 1);
      if Copied = 0 and then Length /= 0 then raise Backend_Error with "GetWindowTextW failed"; end if;
      return UTF.Convert (C.To_Ada (Buffer));
   end Local_Get_Text;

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
            raise Backend_Error with "Native button style change failed";
         end if;
      end if;
      Nodes (I).Owner_Draw := True;
   end Enable_Button_Colours;

   procedure Local_Widget_Set_Background (Driver : in out Native_State; Handle : Handle_Type; Color : Color_Type) is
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
            raise Backend_Error with "Win32 table background failed";
         end if;
      elsif Item.Kind in Window | Panel | Dialog | Tab | Tab_Bar | Label | Text_Entry | Button then
         Brush := Create_Brush (RGB);
         if Brush = System.Null_Address then raise Backend_Error with "CreateSolidBrush failed"; end if;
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
   end Local_Widget_Set_Background;

   procedure Local_Widget_Set_Foreground (Driver : in out Native_State; Handle : Handle_Type; Color : Color_Type) is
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
            raise Backend_Error with "Win32 table foreground failed";
         end if;
      elsif Item.Kind in Label | Text_Entry | Button then
         Enable_Button_Colours (Handle);
         Nodes (I).Foreground := RGB;
         Nodes (I).Has_Foreground := True;
         Ignored := Invalidate (Item.Native, System.Null_Address, 1);
      end if;
   end Local_Widget_Set_Foreground;

   procedure Local_Set_Text_Alignment (Driver : in out Native_State; Handle : Handle_Type;
      Alignment : Text_Alignment_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Style, Old_Style : C.unsigned;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      Old_Style := Window_Style (Item.Native, -16);
      case Item.Kind is
         when Label =>
            Style := (Old_Style and not 16#001F#) or
              (case Alignment is when Left => 0, when Center => 1, when Right => 2);
         when Button =>
            Style := (Old_Style and not 16#0300#) or
              (case Alignment is when Left => 16#0100#, when Center => 16#0300#, when Right => 16#0200#);
         when others => raise Backend_Error with "Invalid alignment target";
      end case;
      if Style /= Old_Style and then not Item.Owner_Draw then
         if Change_Window_Style (Item.Native, -16, Style) = 0 and then Old_Style /= 0 then
            raise Backend_Error with "SetWindowLongW alignment failed";
         end if;
      end if;
      Nodes (I).Alignment := Alignment;
      Ignored := Invalidate (Item.Native, System.Null_Address, 1);
   end Local_Set_Text_Alignment;

   procedure Local_Widget_Set_Minimum_Size (Driver : in out Native_State; Handle : Handle_Type;
                                          Width, Height : Natural) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Root : constant Handle_Type := Layout_Root (Handle);
   begin
      if I = 0 then raise Backend_Error; end if;
      Nodes (I).Min_Width := Width;
      Nodes (I).Min_Height := Height;
      -- Layout of hidden frames is deferred until Show; active redraw
      -- batches apply all mutations together in their outer End_Update.
      if Root /= No_Handle and then not Is_Updating (Root)
        and then Is_Window_Visible (Get_Node (Root).Native) /= 0
        and then Is_Iconic (Get_Node (Root).Native) = 0
      then
         Ensure_Minimum_Size (Root);
         Arrange (Root);
         Redraw_Contents (Root);
         Check_Callback;
      end if;
   end Local_Widget_Set_Minimum_Size;

   procedure Local_Widget_Set_Expansion
     (Handle : Handle_Type; Horizontal, Vertical : Boolean) is
      I : constant Natural := Find (Handle);
      Root : constant Handle_Type := Layout_Root (Handle);
   begin
      if I = 0 then raise Backend_Error; end if;
      if Nodes (I).Kind not in Panel | Button | Label | Text_Entry |
        Checkbox | Selector | Table | Tab_Bar then
         return;
      end if;
      Nodes (I).Expansion_Set := True;
      Nodes (I).Expand_Horizontal := Horizontal;
      Nodes (I).Expand_Vertical := Vertical;
      if Root /= No_Handle and then not Is_Updating (Root)
        and then Is_Window_Visible (Get_Node (Root).Native) /= 0
        and then Is_Iconic (Get_Node (Root).Native) = 0
      then
         Ensure_Minimum_Size (Root);
         Arrange (Root);
         Redraw_Contents (Root);
         Check_Callback;
      end if;
   end Local_Widget_Set_Expansion;

   procedure Apply_Font (Handle : Handle_Type; Size : Positive; Weight : Font_Weight_Type) is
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

   procedure Local_Widget_Set_Font_Size (Driver : in out Native_State; Handle : Handle_Type; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      Apply_Font (Handle, Size, Get_Node (Handle).Font_Weight);
   end Local_Widget_Set_Font_Size;

   procedure Local_Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Handle_Type; Weight : Font_Weight_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Font (Handle, Get_Node (Handle).Font_Size, Weight);
   end Local_Widget_Set_Font_Weight;

   procedure Local_Checkbox_Set_Checked (Driver : in out Native_State; Handle : Handle_Type; Checked : Boolean) is
      pragma Unreferenced (Driver);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Silent_Message (Get_Node (Handle).Native, BM_Setcheck,
                                 (if Checked then 1 else 0), 0);
   end Local_Checkbox_Set_Checked;

   function Local_Checkbox_Is_Checked (Driver : in out Native_State; Handle : Handle_Type) return Boolean is
      pragma Unreferenced (Driver);
   begin
      return Send_Message (Get_Node (Handle).Native, BM_Getcheck, 0, 0) = 1;
   end Local_Checkbox_Is_Checked;

   procedure Local_Selector_Add_Item (Driver : in out Native_State; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
   begin
      if Silent_Message (Target, CB_Addstring, 0,
                         SSE.To_Integer (Buffer'Address)) > Word (Natural'Last)
      then
         raise Backend_Error with "CB_ADDSTRING failed";
      end if;
      Refresh_Selector (Target);
   end Local_Selector_Add_Item;

   procedure Local_Selector_Clear_Items (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      Ignored := Silent_Message (Target, CB_Resetcontent, 0, 0);
      Refresh_Selector (Target);
   end Local_Selector_Clear_Items;

   procedure Local_Selector_Set_Selected (Driver : in out Native_State; Handle : Handle_Type; Index : Natural) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Result : Word;
   begin
      if Index > Native_Count (Send_Message (Target, CB_Getcount, 0, 0)) then
         raise Backend_Error with "Invalid selector index";
      end if;
      Result := Silent_Message (Target, CB_Setcursel, (if Index = 0 then No_Index else Word (Index - 1)), 0);
      if Index /= 0 and then Result /= Word (Index - 1) then
         raise Backend_Error with "CB_SETCURSEL failed";
      end if;
   end Local_Selector_Set_Selected;

   function Local_Selector_Get_Selected (Driver : in out Native_State; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Result : constant Word := Send_Message (Get_Node (Handle).Native, CB_Getcursel, 0, 0);
   begin
      return (if Result = No_Index then 0 else Native_Count (Result) + 1);
   end Local_Selector_Get_Selected;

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
         raise Backend_Error with "Win32 table deselection failed";
      end if;
      if Row /= 0 then
         Item.State := LVIS_Selected or LVIS_Focused;
         if Silent_Message (Target, LVM_Setitemstate, Word (Row - 1), SSE.To_Integer (Item'Address)) = 0 then
            raise Backend_Error with "Win32 table selection failed";
         end if;
      end if;
   end Select_Row;

   procedure Set_Cell (Target : HWND; Row, Column : Positive; Text : String) is
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Item : aliased LV_Item := (Subitem => C.int (Column - 1), Text => Buffer'Address, others => <>);
   begin
      if Silent_Message (Target, LVM_Setitemtext, Word (Row - 1), SSE.To_Integer (Item'Address)) = 0 then
         raise Backend_Error with "LVM_SETITEMTEXTW failed";
      end if;
   end Set_Cell;

   procedure Local_Table_Add_Column (Driver : in out Native_State; Handle : Handle_Type; Title : String; Width : Positive; Click_Event : Event_Id) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      Column : aliased LV_Column := (Mask => LVCF_Width or LVCF_Text, Width => C.int (Width),
                                   Text => Buffer'Address, others => <>);
      Result : Word;
      Index : constant Positive := Find (Handle);
   begin
      Nodes (Index).Column_Events.Append (Click_Event);
      Result := Silent_Message (Target, LVM_Insertcolumn, Word (Column_Count (Target)), SSE.To_Integer (Column'Address));
      if Result > Word (Natural'Last) then
         Nodes (Index).Column_Events.Delete_Last;
         raise Backend_Error with "LVM_INSERTCOLUMNW failed";
      end if;
      -- Ensure a header created lazily with the first column uses the row font.
      if Result = 0 and then Get_Node (Handle).Font /= System.Null_Address then
         Set_Control_Font (Target, Table, Get_Node (Handle).Font, Repaint => not Is_Updating (Handle));
      end if;
   end Local_Table_Add_Column;

   procedure Local_Table_Set_Column_Title (Driver : in out Native_State; Handle : Handle_Type; Column : Column_Index; Title : String) is
      pragma Unreferenced (Driver);
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      Data : aliased LV_Column := (Mask => LVCF_Text, Text => Buffer'Address, others => <>);
   begin
      if Silent_Message (Get_Node (Handle).Native, LVM_Setcolumn, Word (Column - 1), SSE.To_Integer (Data'Address)) = 0 then
         raise Backend_Error with "LVM_SETCOLUMNW failed";
      end if;
   end Local_Table_Set_Column_Title;

   procedure Local_Table_Set_Column_Width (Driver : in out Native_State; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Silent_Message (Get_Node (Handle).Native, LVM_Setcolumnwidth,
                         Word (Column - 1), Word (Width)) = 0
      then
         raise Backend_Error with "LVM_SETCOLUMNWIDTH failed";
      end if;
   end Local_Table_Set_Column_Width;

   procedure Local_Table_Add_Row (Driver : in out Native_State; Handle : Handle_Type; Cells : Cell_Array) is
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
      if Index > Word (Natural'Last - 1) then raise Backend_Error with "LVM_INSERTITEMW failed"; end if;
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
   end Local_Table_Add_Row;

   procedure Local_Table_Set_Row_Background
     (Driver : in out Native_State; Handle : Handle_Type; Row : Row_Index; Color : Color_Type) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      RGB : constant Word := Word (Color.Red) + 256 * Word (Color.Green) + 65_536 * Word (Color.Blue);
      Data : aliased LV_Item := (Mask => LVIF_Param, Index => C.int (Row - 1),
                                Param => RGB + 1, others => <>);
      Ignored : Word;
      pragma Unreferenced (Ignored);
   begin
      if Silent_Message (Target, LVM_Setitem, 0, SSE.To_Integer (Data'Address)) = 0 then
         raise Backend_Error with "LVM_SETITEMW failed";
      end if;
      Ignored := Send_Message (Target, LVM_Redrawitems, Word (Row - 1), Word (Row - 1));
   end Local_Table_Set_Row_Background;

   procedure Local_Table_Remove_Row (Driver : in out Native_State; Handle : Handle_Type; Row : Positive) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
      Previous : constant Natural := Selected_Row (Target);
      Selection : constant Natural := (if Previous = Row then 0
         elsif Previous > Row then Previous - 1 else Previous);
   begin
      if Silent_Message (Target, LVM_Deleteitem, Word (Row - 1), 0) = 0 then
         raise Backend_Error with "LVM_DELETEITEM failed";
      end if;
      if Selected_Row (Target) /= Selection then Select_Row (Target, Selection); end if;
   end Local_Table_Remove_Row;

   procedure Local_Table_Set_Cell (Driver : in out Native_State; Handle : Handle_Type; Row, Column : Positive; Text : String) is
      pragma Unreferenced (Driver);
   begin
      Set_Cell (Get_Node (Handle).Native, Row, Column, Text);
   end Local_Table_Set_Cell;

   function Local_Table_Get_Cell (Driver : in out Native_State; Handle : Handle_Type; Row, Column : Positive) return String is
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
         if Capacity > C.int'Last / 2 then raise Backend_Error with "Win32 table text too long"; end if;
         Capacity := Capacity * 2;
      end loop;
   end Local_Table_Get_Cell;

   procedure Local_Table_Clear_Rows (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Target : constant HWND := Get_Node (Handle).Native;
   begin
      if Row_Count (Target) /= 0 and then Silent_Message (Target, LVM_Deleteallitems, 0, 0) = 0 then
         raise Backend_Error with "LVM_DELETEALLITEMS failed";
      end if;
   end Local_Table_Clear_Rows;

   function Local_Table_Row_Count (Driver : in out Native_State; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Row_Count (Get_Node (Handle).Native);
   end Local_Table_Row_Count;

   function Local_Table_Column_Count (Driver : in out Native_State; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Column_Count (Get_Node (Handle).Native);
   end Local_Table_Column_Count;

   procedure Local_Table_Set_Selected_Row (Driver : in out Native_State; Handle : Handle_Type; Row : Natural) is
      pragma Unreferenced (Driver);
   begin
      Select_Row (Get_Node (Handle).Native, Row);
   end Local_Table_Set_Selected_Row;

   function Local_Table_Get_Selected_Row (Driver : in out Native_State; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Selected_Row (Get_Node (Handle).Native);
   end Local_Table_Get_Selected_Row;

   procedure Local_Menu_Add_Separator (Driver : in out Native_State; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
   begin
      if Native_Append_Menu (Item.Native, MF_Separator, 0, System.Null_Address) = 0 then
         raise Backend_Error with "AppendMenuW separator failed";
      end if;
      Redraw_Menu (Handle);
   end Local_Menu_Add_Separator;

   function Local_Message_Dialog (Driver : in out Native_State; Parent : Handle_Type;
      Title, Text : String; Kind : Message_Kind_Type; Confirm : Boolean) return Dialog_Result_Type is
      pragma Unreferenced (Driver);
      Caption : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      -- MB_YESNO | MB_ICONQUESTION | MB_DEFBUTTON2; default to No for deletion.
      Flags : constant C.unsigned :=
        (if Confirm then 16#124# else
           (case Kind is
              when Information => 16#40#,
              when Warning => 16#30#,
              when Error => 16#10#));
      Result : C.int;
      Owner : constant HWND := Get_Node (Parent).Native;
   begin
      if Modal_Active or else Stop_Requested then raise Backend_Error with "Nested modal dialog"; end if;
      Modal_Active := True;
      begin
         Result := Native_Message_Box (Owner, Buffer'Address, Caption'Address, Flags);
      exception
         when others => Modal_Active := False; raise;
      end;
      Modal_Active := False;
      Check_Callback;
      if Result = 0 then raise Backend_Error with "MessageBoxW failed"; end if;
      return (if (Confirm and then Result = 6) or else (not Confirm and then Result = 1)
              then Accepted else Cancelled);
   end Local_Message_Dialog;

   function COM_Method (Object : System.Address; Slot : Natural) return System.Address is
      Vtable : constant System.Address := Address_Access.To_Pointer (Object).all;
   begin
      return Address_Access.To_Pointer
        (Vtable + SSE.Storage_Offset (Slot * (System.Address'Size / System.Storage_Unit))).all;
   end COM_Method;

   procedure Check_COM (Status : C.long; Operation : String) is
   begin
      if Status < 0 then
         raise Backend_Error with Operation & " failed (HRESULT" & C.long'Image (Status) & ")";
      end if;
   end Check_COM;

   -- Decode from memory and copy pixels into an independently owned top-down
   -- DIB, so neither the original PNG nor any COM stream survives the call.
   procedure Decode_PNG
     (Data : Ada.Streams.Stream_Element_Array;
      Bitmap : out System.Address; Width, Height : out Natural) is
      Factory, Stream, Decoder, Frame, Converted : aliased System.Address := System.Null_Address;
      Bits : aliased System.Address := System.Null_Address;
      W, H : aliased C.unsigned := 0;
      Format : aliased GUID;
      Info : aliased Bitmap_Info_Header;
      Image_Size : C.unsigned;
      Initialized : Boolean := False;
      Result : System.Address := System.Null_Address;
      Ignored : C.int;
      pragma Unreferenced (Ignored);

      procedure Release (Object : in out System.Address) is
         Count : C.unsigned;
         pragma Unreferenced (Count);
      begin
         if Object /= System.Null_Address then
            Count := As_Release (COM_Method (Object, COM_Release_Slot)).all (Object);
            Object := System.Null_Address;
         end if;
      end Release;

      procedure Cleanup is
      begin
         Release (Converted);
         Release (Frame);
         Release (Decoder);
         Release (Stream);
         Release (Factory);
         if Initialized then COM_Uninitialize; Initialized := False; end if;
      end Cleanup;
   begin
      Bitmap := System.Null_Address;
      Width := 0;
      Height := 0;
      if Data'Length = 0 then return; end if;
      if Data'Length > Long_Long_Integer (C.unsigned'Last) then
         raise Backend_Error with "Win32: PNG buffer too large";
      end if;
      Check_COM (COM_Initialize (System.Null_Address, 2), "CoInitializeEx");
      Initialized := True;
      Check_COM (COM_Create (CLSID_WIC_Factory'Address, System.Null_Address, 1,
                             IID_WIC_Factory'Address, Factory'Access), "WIC factory");
      Stream := Memory_Stream (Data (Data'First)'Address, C.unsigned (Data'Length));
      if Stream = System.Null_Address then raise Backend_Error with "Win32: PNG stream allocation failed"; end if;
      Check_COM (As_WIC_Decoder (COM_Method (Factory, WIC_Decoder_Slot)).all
                 (Factory, Stream, System.Null_Address, 0, Decoder'Access), "WIC PNG decoder");
      Check_COM (As_WIC_Format (COM_Method (Decoder, WIC_Format_Slot)).all
                 (Decoder, Format'Access), "WIC container format");
      if Format /= WIC_PNG then raise Backend_Error with "Win32: icon must be PNG"; end if;
      Check_COM (As_WIC_Frame (COM_Method (Decoder, WIC_Frame_Slot)).all
                 (Decoder, 0, Frame'Access), "WIC PNG frame");
      Check_COM (WIC_Convert (WIC_PBGRA'Address, Frame, Converted'Access), "WIC PBGRA conversion");
      Check_COM (As_WIC_Size (COM_Method (Converted, WIC_Size_Slot)).all
                 (Converted, W'Access, H'Access), "WIC image size");
      if W = 0 or else H = 0 or else W > C.unsigned (C.long'Last)
        or else H > C.unsigned (C.long'Last)
        or else W > C.unsigned'Last / H / 4 then
         raise Backend_Error with "Win32: PNG dimensions out of range";
      end if;
      Image_Size := 4 * W * H;
      Info := (C.unsigned (Bitmap_Info_Header'Size / System.Storage_Unit),
               C.long (W), -C.long (H), 1, 32, 0, Image_Size, 0, 0, 0, 0);
      Result := Create_DIB (System.Null_Address, Info'Address, 0, Bits'Access, System.Null_Address, 0);
      if Result = System.Null_Address or else Bits = System.Null_Address then
         raise Backend_Error with "Win32: CreateDIBSection failed";
      end if;
      Check_COM (As_WIC_Copy (COM_Method (Converted, WIC_Copy_Slot)).all
                 (Converted, System.Null_Address, W * 4, Image_Size, Bits), "WIC CopyPixels");
      Cleanup;
      Width := Natural (W);
      Height := Natural (H);
      Bitmap := Result;
   exception
      when others =>
         Cleanup;
         if Result /= System.Null_Address then Ignored := Delete_GDI_Object (Result); end if;
         raise;
   end Decode_PNG;

   procedure Local_Button_Set_Icon
     (Handle : Handle_Type; Data : Ada.Streams.Stream_Element_Array) is
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
      Root : constant Handle_Type := Layout_Root (Handle);
      Bitmap : System.Address := System.Null_Address;
      W, H : Natural := 0;
      Replaced : Boolean := False;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      Decode_PNG (Data, Bitmap, W, H);
      if Bitmap /= System.Null_Address then Enable_Button_Colours (Handle); end if;
      Nodes (I).Icon_Bitmap := Bitmap;
      Nodes (I).Icon_Width := W;
      Nodes (I).Icon_Height := H;
      Replaced := True;
      if Root /= No_Handle and then not Is_Updating (Root)
        and then Is_Window_Visible (Get_Node (Root).Native) /= 0
        and then Is_Iconic (Get_Node (Root).Native) = 0 then
         Ensure_Minimum_Size (Root);
         Arrange (Root);
         Redraw_Contents (Root);
         Check_Callback;
      end if;
      Ignored := Invalidate (Item.Native, System.Null_Address, 1);
      if Item.Icon_Bitmap /= System.Null_Address then Ignored := Delete_GDI_Object (Item.Icon_Bitmap); end if;
   exception
      when others =>
         if Replaced then
            Nodes (I).Icon_Bitmap := Item.Icon_Bitmap;
            Nodes (I).Icon_Width := Item.Icon_Width;
            Nodes (I).Icon_Height := Item.Icon_Height;
            Ignored := Invalidate (Item.Native, System.Null_Address, 1);
         end if;
         if Bitmap /= System.Null_Address then Ignored := Delete_GDI_Object (Bitmap); end if;
         raise;
   end Local_Button_Set_Icon;

   function Local_File_Dialog (Driver : in out Native_State; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver);
      Owner : constant HWND := Get_Node (Parent).Native;
      Caption : aliased constant C.wchar_array := C.To_C (UTF.Convert (Title));
      File_Name : aliased constant C.wchar_array := C.To_C (UTF.Convert (Default_Name));
      Dialog_Object, Shell_Item, Path : aliased System.Address := System.Null_Address;
      Options : aliased C.unsigned := 0;
      Status : C.long;
      Initialized : Boolean := False;

      procedure Release (Object : in out System.Address) is
         Count : C.unsigned;
         pragma Unreferenced (Count);
      begin
         if Object /= System.Null_Address then
            Count := As_Release (COM_Method (Object, COM_Release_Slot)).all (Object);
            Object := System.Null_Address;
         end if;
      end Release;

      procedure Cleanup is
      begin
         if Path /= System.Null_Address then
            COM_Free (Path);
            Path := System.Null_Address;
         end if;
         Release (Shell_Item);
         Release (Dialog_Object);
         if Initialized then
            COM_Uninitialize;
            Initialized := False;
         end if;
         Modal_Active := False;
      end Cleanup;
   begin
      if Modal_Active or else Stop_Requested then raise Backend_Error with "Nested modal dialog"; end if;
      Modal_Active := True;
      begin
         -- A separate reference to the GUI thread's STA, balanced even if
         -- already initialized (S_FALSE). Never uninitialize a failed call.
         Check_COM (COM_Initialize (System.Null_Address, 2), "CoInitializeEx");
         Initialized := True;
         Check_COM (COM_Create
           ((if Mode = Save_Mode then CLSID_File_Save'Address else CLSID_File_Open'Address),
            System.Null_Address, 1, IID_File_Dialog'Address, Dialog_Object'Access), "CoCreateInstance(IFileDialog)");
         Check_COM (As_Get_Options (COM_Method (Dialog_Object, File_Get_Options_Slot)).all
                    (Dialog_Object, Options'Access), "IFileDialog.GetOptions");
         Options := Options or FOS_Forcefilesystem or FOS_Nochangedir or FOS_Pathmustexist;
         case Mode is
            when Open_Mode =>
               Options := Options or FOS_Filemustexist;
            when Save_Mode =>
               Options := (Options and not FOS_Filemustexist) or FOS_Overwriteprompt;
            when Directory_Mode =>
               Options := (Options and not FOS_Filemustexist) or FOS_Pickfolders;
         end case;
         Check_COM (As_Set_Options (COM_Method (Dialog_Object, File_Set_Options_Slot)).all
                    (Dialog_Object, Options), "IFileDialog.SetOptions");
         Check_COM (As_Set_Text (COM_Method (Dialog_Object, File_Set_Title_Slot)).all
                    (Dialog_Object, Caption'Address), "IFileDialog.SetTitle");
         if Mode = Save_Mode and then Default_Name'Length /= 0 then
            Check_COM (As_Set_Text (COM_Method (Dialog_Object, File_Set_Name_Slot)).all
                       (Dialog_Object, File_Name'Address), "IFileDialog.SetFileName");
         end if;
         Status := As_Show (COM_Method (Dialog_Object, File_Show_Slot)).all (Dialog_Object, Owner);
         Check_Callback;
         if Status = HRESULT_Cancelled then
            Cleanup;
            return "";
         end if;
         Check_COM (Status, "IFileDialog.Show");
         Check_COM (As_Get_Result (COM_Method (Dialog_Object, File_Get_Result_Slot)).all
                    (Dialog_Object, Shell_Item'Access), "IFileDialog.GetResult");
         Check_COM (As_Get_Name (COM_Method (Shell_Item, Shell_Get_Display_Name_Slot)).all
                    (Shell_Item, SIGDN_Filesyspath, Path'Access), "IShellItem.GetDisplayName");
         if Path = System.Null_Address then raise Backend_Error with "File dialog returned no path"; end if;
         -- Use the actual Unicode path length, not a MAX_PATH-sized buffer.
         declare
            Length : constant C.int := Wide_Length (Path);
            Buffer : C.wchar_array (0 .. C.size_t (Length))
              with Import, Address => Path;
            Result : constant String := UTF.Convert (C.To_Ada (Buffer));
         begin
            Cleanup;
            return Result;
         end;
      exception
         when others =>
            Cleanup;
            raise;
      end;
   end Local_File_Dialog;

   procedure Local_Dialog_Add_Response_Button (Driver : in out Native_State; Handle : Handle_Type;
      Text : String; Result : Dialog_Result_Type) is
      Response : Handle_Type;
      pragma Unreferenced (Response);
   begin
      if Active_Dialog = Handle then raise Backend_Error with "Dialog is active"; end if;
      Response := Create_Widget (Driver, Response_Button, Handle, Text, 0, 0,
                                 No_Event, No_Event, Response => Result);
   end Local_Dialog_Add_Response_Button;

   procedure Disable_Modal_Windows is
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      for I in 1 .. Natural (Nodes.Length) loop
         if Nodes (I).Kind = Window and then Is_Window_Enabled (Nodes (I).Native) /= 0 then
            Nodes (I).Modal_Disabled := True;
            Ignored := Enable_Window (Nodes (I).Native, 0);
         end if;
      end loop;
   end Disable_Modal_Windows;

   procedure Restore_Modal_Windows is
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      for I in 1 .. Natural (Nodes.Length) loop
         if Nodes (I).Modal_Disabled then
            Nodes (I).Modal_Disabled := False;
            Ignored := Enable_Window (Nodes (I).Native, 1);
         end if;
      end loop;
   end Restore_Modal_Windows;

   -- Drop captured identities of the closing modal, including when a
   -- callback ended the dialog before the rest of its FIFO was dispatched.
   -- Keep ordinary-window events for the next outer dispatch.
   procedure Discard_Modal_Events (Handle : Handle_Type) is
      function Is_Modal_Event (Event : Event_Id) return Boolean is
         Current : Natural;
      begin
         if In_Closing_Dialog /= null and then In_Closing_Dialog.all (Event) then return True; end if;
         for I in 1 .. Natural (Nodes.Length) loop
            if Nodes (I).Event = Event or else Nodes (I).Activation = Event
              or else Nodes (I).Column_Events.Contains (Event) then
               Current := I;
               while Current /= 0 loop
                  if Nodes (Current).Handle = Handle then return True; end if;
                  Current := Find (Nodes (Current).Parent);
               end loop;
            end if;
         end loop;
         return False;
      end Is_Modal_Event;
   begin
      for I in reverse 1 .. Natural (Events.Length) loop
         if Is_Modal_Event (Events (I)) then Events.Delete (I); end if;
      end loop;
   end Discard_Modal_Events;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Handle_Type) return Dialog_Result_Type is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Owner : constant HWND := Get_Node (Item.Parent).Native;
      Message : aliased Native_Message;
      Owner_Area, Dialog_Area : aliased Rect;
      Status, Ignored : C.int;
      Previous_Active : HWND;
      Event : Event_Id;
      pragma Unreferenced (Ignored, Previous_Active);

      procedure Cleanup is
      begin
         -- Suppress notifications while hiding and restoring the owner.
         Modal_Done := True;
         Restore_Modal_Windows;
         Ignored := Show_Window (Item.Native, SW_Hide);
         if Is_Window_Visible (Owner) /= 0 and then Is_Window_Enabled (Owner) /= 0 then
            Previous_Active := Set_Active_Window (Owner);
         end if;
         Active_Dialog := No_Handle;
         Modal_Active := False;
         Modal_Done := False;
         Discard_Modal_Events (Handle);
      end Cleanup;
   begin
      if Modal_Active or else Stop_Requested then raise Backend_Error with "Nested modal dialog"; end if;
      Modal_Active := True;
      Active_Dialog := Handle;
      Modal_Done := False;
      Modal_Result := Cancelled;
      begin
         Disable_Modal_Windows;
         Ensure_Minimum_Size (Handle);
         if Window_Rect (Owner, Owner_Area'Access) /= 0
           and then Window_Rect (Item.Native, Dialog_Area'Access) /= 0 then
            Ignored := Set_Window_Pos (Item.Native, System.Null_Address,
               C.int (Owner_Area.Left + ((Owner_Area.Right - Owner_Area.Left)
                      - (Dialog_Area.Right - Dialog_Area.Left)) / 2),
               C.int (Owner_Area.Top + ((Owner_Area.Bottom - Owner_Area.Top)
                      - (Dialog_Area.Bottom - Dialog_Area.Top)) / 2),
               0, 0, SWP_Nozorder or SWP_Noactivate or 1); -- SWP_NOSIZE
         end if;
         Arrange (Handle);
         Ignored := Show_Window (Item.Native, SW_Show);
         Previous_Active := Set_Active_Window (Item.Native);
         Redraw_Contents (Handle);
         Check_Callback;
         while not Modal_Done and then not Stop_Requested loop
            while not Modal_Done and then not Stop_Requested and then not Events.Is_Empty loop
               Event := Events.First_Element;
               Events.Delete_First;
               if Emit_Event /= null then Emit_Event.all (Event); end if;
               Check_Callback;
            end loop;
            exit when Modal_Done or else Stop_Requested;
            Status := Get_Message (Message'Access, System.Null_Address, 0, 0);
            if Status < 0 then raise Backend_Error with "GetMessageW failed in dialog"; end if;
            if Status = 0 then
               Finish_Custom_Modal (Cancelled);
               if Running then Stop_Requested := True; end if;
               exit;
            end if;
            Dispatch_Queued_Message (Message'Access, Dialog_Window => Item.Native);
            Check_Callback;
         end loop;
      exception
         when others =>
            Cleanup;
            raise;
      end;
      Cleanup;
      Check_Callback;
      return Modal_Result;
   end Local_Dialog_Run_Modal;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Handle_Type;
      Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Active_Dialog /= Handle or else Modal_Done then
         raise Backend_Error with "Dialog is not modal";
      end if;
      Finish_Custom_Modal (Result);
   end Local_Dialog_End_Modal;

   -- Internal test-only injection ABI, shared by the native queue test.
   -- Capture non-reused event identities before Run, never native HWNDs.
   function Queue_Test (Count : C.int; Activation : Boolean;
      Buttons_Only : Boolean := False) return C.int is
      Event : Event_Id := No_Event;
      Found : Boolean := False;
   begin
      if Running or else Modal_Active or else Count <= 0 then return 0; end if;
      for Item of Nodes loop
         if Item.Kind = Button or else (not Buttons_Only and then Item.Kind in Selector | Table | Menu_Item) then
            if Found then return 0; end if;
            Found := True;
            Event := (if Activation then Item.Activation else Item.Event);
         end if;
      end loop;
      if not Found or else Event = No_Event then return 0; end if;
      for I in 1 .. Count loop
         Events.Append (Event);
      end loop;
      return 1;
   exception
      when others => return 0;
   end Queue_Test;

   function Test_Queue (Count : C.int) return C.int
     with Export, Convention => C, External_Name => "nat_test_queue";
   function Test_Queue (Count : C.int) return C.int is
   begin
      return Queue_Test (Count, False);
   end Test_Queue;

   function Test_Queue_Activation (Count : C.int) return C.int
     with Export, Convention => C, External_Name => "nat_test_queue_activation";
   function Test_Queue_Activation (Count : C.int) return C.int is
   begin
      return Queue_Test (Count, True);
   end Test_Queue_Activation;

   function Test_Queue_Button (Count : C.int) return C.int
     with Export, Convention => C, External_Name => "nat_test_queue_button";
   function Test_Queue_Button (Count : C.int) return C.int is
   begin
      return Queue_Test (Count, False, Buttons_Only => True);
   end Test_Queue_Button;

   -- Typed objects adapt the native implementation. No handle escapes this package.
   type Native_Object is abstract limited new Object_Type with record
      Handle : Handle_Type := No_Handle;
   end record;
   overriding procedure Object_Destroy
     (Item : in out Native_Object);
   overriding function Object_Is_Alive
     (Item : Native_Object)
      return Boolean;

   type Native_Widget is abstract new Native_Object and Widget_Type with null record;
   overriding procedure Widget_Show
     (Item : in out Native_Widget);
   overriding procedure Widget_Set_Background
     (Item : in out Native_Widget;
      Color : Color_Type);
   overriding procedure Widget_Set_Foreground
     (Item : in out Native_Widget;
      Color : Color_Type);
   overriding procedure Widget_Set_Font_Size
     (Item : in out Native_Widget;
      Size : Positive);
   overriding procedure Widget_Set_Font_Weight
     (Item : in out Native_Widget;
      Weight : Font_Weight_Type);
   overriding procedure Widget_Set_Minimum_Size
     (Item : in out Native_Widget;
      Width, Height : Natural);
   overriding procedure Widget_Set_Expansion
     (Item : in out Native_Widget;
      Horizontal, Vertical : Boolean);

   type Native_Container is abstract new Native_Widget and Container_Type with null record;
   overriding procedure Container_Set_Layout
     (Item : in out Native_Container;
      Mode : Layout_Type;
      Padding, Spacing : Natural;
      Columns : Positive);

   type Native_Application is new Native_Object and Application_Type with null record;
   overriding procedure Application_Run
     (Item : in out Native_Application);
   overriding procedure Application_Stop
     (Item : in out Native_Application);

   type Native_Window is new Native_Container and Window_Type with null record;
   overriding procedure Window_Begin_Update (Item : in out Native_Window);
   overriding procedure Window_End_Update (Item : in out Native_Window);
   type Native_Panel is new Native_Container and Panel_Type with null record;

   type Native_Button is new Native_Widget and Button_Type with null record;
   overriding procedure Button_Set_Text_Alignment
     (Item : in out Native_Button;
      Alignment : Text_Alignment_Type);
   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array);

   type Native_Label is new Native_Widget and Label_Type with null record;
   overriding procedure Label_Set_Text
     (Item : in out Native_Label;
      Text : String);
   overriding function Label_Get_Text
     (Item : in out Native_Label)
      return String;
   overriding procedure Label_Set_Text_Alignment
     (Item : in out Native_Label;
      Alignment : Text_Alignment_Type);

   type Native_Entry is new Native_Widget and Entry_Type with null record;
   overriding procedure Entry_Set_Text
     (Item : in out Native_Entry;
      Text : String);
   overriding function Entry_Get_Text
     (Item : in out Native_Entry)
      return String;

   type Native_Checkbox is new Native_Widget and Checkbox_Type with null record;
   overriding procedure Checkbox_Set_Checked
     (Item : in out Native_Checkbox;
      Checked : Boolean);
   overriding function Checkbox_Is_Checked
     (Item : in out Native_Checkbox)
      return Boolean;

   type Native_Selector is new Native_Widget and Selector_Type with null record;
   overriding procedure Selector_Add_Item
     (Item : in out Native_Selector;
      Text : String);
   overriding procedure Selector_Clear
     (Item : in out Native_Selector);
   overriding procedure Selector_Set_Selected
     (Item : in out Native_Selector;
      Index : Item_Selection);
   overriding function Selector_Get_Selected
     (Item : in out Native_Selector)
      return Item_Selection;

   type Native_Table is new Native_Widget and Table_Type with null record;
   overriding procedure Table_Add_Column
     (Item : in out Native_Table;
      Title : String;
      Width : Positive;
      Click_Event : Event_Id);
   overriding procedure Table_Set_Column_Title
     (Item : in out Native_Table;
      Column : Column_Index;
      Title : String);
   overriding procedure Table_Set_Column_Width
     (Item : in out Native_Table;
      Column : Column_Index;
      Width : Positive);
   overriding procedure Table_Add_Row
     (Item : in out Native_Table;
      Cells : Cell_Array);
   overriding procedure Table_Set_Row_Background
     (Item : in out Native_Table;
      Row : Row_Index;
      Color : Color_Type);
   overriding procedure Table_Remove_Row
     (Item : in out Native_Table;
      Row : Row_Index);
   overriding procedure Table_Set_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index;
      Text : String);
   overriding function Table_Get_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index)
      return String;
   overriding procedure Table_Clear
     (Item : in out Native_Table);
   overriding function Table_Row_Count
     (Item : in out Native_Table)
      return Natural;
   overriding function Table_Column_Count
     (Item : in out Native_Table)
      return Natural;
   overriding procedure Table_Select_Row
     (Item : in out Native_Table;
      Row : Row_Selection);
   overriding function Table_Selected_Row
     (Item : in out Native_Table)
      return Row_Selection;

   type Native_Menu_Bar is new Native_Object and Menu_Bar_Type with null record;

   type Native_Menu is new Native_Object and Menu_Type with null record;
   overriding procedure Menu_Add_Separator
     (Item : in out Native_Menu);

   type Native_Menu_Item is new Native_Object and Menu_Item_Type with null record;

   type Native_Dialog is new Native_Container and Dialog_Type with null record;
   overriding procedure Dialog_Add_Response_Button
     (Item : in out Native_Dialog;
      Text : String;
      Result : Dialog_Result_Type);
   overriding function Dialog_Run_Modal
     (Item : in out Native_Dialog)
      return Dialog_Result_Type;
   overriding procedure Dialog_End_Modal
     (Item : in out Native_Dialog;
      Result : Dialog_Result_Type);

   type Native_Tab_Bar is new Native_Widget and Tab_Bar_Type with null record;
   overriding procedure Tab_Bar_Set_Selected
     (Item : in out Native_Tab_Bar;
      Index : Tab_Index);
   overriding function Tab_Bar_Get_Selected
     (Item : in out Native_Tab_Bar)
      return Tab_Selection;

   type Native_Tab is new Native_Container and Tab_Type with null record;

   function Live_Handle (Item : Object_Type'Class) return Object_Handle is
   begin
      if Item not in Native_Object'Class then
         raise Backend_Error with "Object belongs to another backend";
      end if;
      if Native_Object'Class (Item).Handle = No_Handle then
         raise Backend_Error with "Object is not alive";
      end if;
      return Native_Object'Class (Item).Handle;
   end Live_Handle;

   procedure Check_Text (Text : String) is
   begin
      for Ch of Text loop
         if Ch = Character'Val (0) then
            raise Backend_Error with "NUL in text";
         end if;
      end loop;
   end Check_Text;

   overriding procedure Object_Destroy
     (Item : in out Native_Object) is
   begin
      if Item.Handle /= No_Handle then
         Local_Object_Destroy (Backend_State, Item.Handle);
         Item.Handle := No_Handle;
      end if;
   end Object_Destroy;

   overriding function Object_Is_Alive
     (Item : Native_Object)
      return Boolean is
   begin
      return Item.Handle /= No_Handle;
   end Object_Is_Alive;

   overriding procedure Widget_Show
     (Item : in out Native_Widget) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Native_Widget'Class (Item) in Native_Dialog'Class then
         raise Backend_Error with "Use Run_Modal for dialogs";
      end if;
      Local_Widget_Show (Backend_State, H);
   end Widget_Show;

   overriding procedure Widget_Set_Background
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Background (Backend_State, H, Color);
   end Widget_Set_Background;

   overriding procedure Widget_Set_Foreground
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Foreground (Backend_State, H, Color);
   end Widget_Set_Foreground;

   overriding procedure Widget_Set_Font_Size
     (Item : in out Native_Widget;
      Size : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Font_Size (Backend_State, H, Size);
   end Widget_Set_Font_Size;

   overriding procedure Widget_Set_Font_Weight
     (Item : in out Native_Widget;
      Weight : Font_Weight_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Font_Weight (Backend_State, H, Weight);
   end Widget_Set_Font_Weight;

   overriding procedure Widget_Set_Minimum_Size
     (Item : in out Native_Widget;
      Width, Height : Natural) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Minimum_Size (Backend_State, H, Width, Height);
   end Widget_Set_Minimum_Size;

   overriding procedure Widget_Set_Expansion
     (Item : in out Native_Widget;
      Horizontal, Vertical : Boolean) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Expansion (H, Horizontal, Vertical);
   end Widget_Set_Expansion;

   overriding procedure Container_Set_Layout
     (Item : in out Native_Container;
      Mode : Layout_Type;
      Padding, Spacing : Natural;
      Columns : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Container_Set_Layout (Backend_State, H, Mode, Padding, Spacing, Columns);
   end Container_Set_Layout;

   overriding procedure Application_Run
     (Item : in out Native_Application) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Running or else Modal_Active then raise Backend_Error with "Nested application loop"; end if;
      Local_Application_Run (Backend_State, H);
   end Application_Run;

   overriding procedure Application_Stop
     (Item : in out Native_Application) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Application_Stop (Backend_State, H);
   end Application_Stop;

   overriding procedure Window_Begin_Update (Item : in out Native_Window) is
   begin
      Local_Window_Begin_Update (Backend_State, Live_Handle (Item));
   end Window_Begin_Update;

   overriding procedure Window_End_Update (Item : in out Native_Window) is
   begin
      Local_Window_End_Update (Backend_State, Live_Handle (Item));
   end Window_End_Update;

   overriding procedure Button_Set_Text_Alignment
     (Item : in out Native_Button;
      Alignment : Text_Alignment_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Set_Text_Alignment (Backend_State, H, Alignment);
   end Button_Set_Text_Alignment;

   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Button_Set_Icon (H, Data);
   end Button_Set_Icon;

   overriding procedure Label_Set_Text
     (Item : in out Native_Label;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Set_Text (Backend_State, H, Text);
   end Label_Set_Text;

   overriding function Label_Get_Text
     (Item : in out Native_Label)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Get_Text (Backend_State, H);
   end Label_Get_Text;

   overriding procedure Label_Set_Text_Alignment
     (Item : in out Native_Label;
      Alignment : Text_Alignment_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Set_Text_Alignment (Backend_State, H, Alignment);
   end Label_Set_Text_Alignment;

   overriding procedure Entry_Set_Text
     (Item : in out Native_Entry;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Set_Text (Backend_State, H, Text);
   end Entry_Set_Text;

   overriding function Entry_Get_Text
     (Item : in out Native_Entry)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Get_Text (Backend_State, H);
   end Entry_Get_Text;

   overriding procedure Checkbox_Set_Checked
     (Item : in out Native_Checkbox;
      Checked : Boolean) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Checkbox_Set_Checked (Backend_State, H, Checked);
   end Checkbox_Set_Checked;

   overriding function Checkbox_Is_Checked
     (Item : in out Native_Checkbox)
      return Boolean is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Checkbox_Is_Checked (Backend_State, H);
   end Checkbox_Is_Checked;

   overriding procedure Selector_Add_Item
     (Item : in out Native_Selector;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Selector_Add_Item (Backend_State, H, Text);
   end Selector_Add_Item;

   overriding procedure Selector_Clear
     (Item : in out Native_Selector) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Selector_Clear_Items (Backend_State, H);
   end Selector_Clear;

   overriding procedure Selector_Set_Selected
     (Item : in out Native_Selector;
      Index : Item_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Selector_Set_Selected (Backend_State, H, Index);
   end Selector_Set_Selected;

   overriding function Selector_Get_Selected
     (Item : in out Native_Selector)
      return Item_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Selector_Get_Selected (Backend_State, H);
   end Selector_Get_Selected;

   overriding procedure Table_Add_Column
     (Item : in out Native_Table;
      Title : String;
      Width : Positive;
      Click_Event : Event_Id) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Local_Table_Row_Count (Backend_State, H) /= 0 then
         raise Backend_Error with "Table is not empty";
      end if;
      Local_Table_Add_Column (Backend_State, H, Title, Width, Click_Event);
   end Table_Add_Column;

   overriding procedure Table_Set_Column_Title
     (Item : in out Native_Table;
      Column : Column_Index;
      Title : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Column > Local_Table_Column_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Local_Table_Set_Column_Title (Backend_State, H, Column, Title);
   end Table_Set_Column_Title;

   overriding procedure Table_Set_Column_Width
     (Item : in out Native_Table;
      Column : Column_Index;
      Width : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Local_Table_Column_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Local_Table_Set_Column_Width (Backend_State, H, Column, Width);
   end Table_Set_Column_Width;

   overriding procedure Table_Add_Row
     (Item : in out Native_Table;
      Cells : Cell_Array) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Cells'Length = 0 or else Cells'Length /= Local_Table_Column_Count (Backend_State, H) then
         raise Backend_Error with "Invalid cell count";
      end if;
      for Cell of Cells loop
         Check_Text (Ada.Strings.Unbounded.To_String (Cell));
      end loop;
      Local_Table_Add_Row (Backend_State, H, Cells);
   end Table_Add_Row;

   overriding procedure Table_Set_Row_Background
     (Item : in out Native_Table;
      Row : Row_Index;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Row_Background (Backend_State, H, Row, Color);
   end Table_Set_Row_Background;

   overriding procedure Table_Remove_Row
     (Item : in out Native_Table;
      Row : Row_Index) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Remove_Row (Backend_State, H, Row);
   end Table_Remove_Row;

   overriding procedure Table_Set_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      if Column > Local_Table_Column_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Local_Table_Row_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Cell (Backend_State, H, Row, Column, Text);
   end Table_Set_Cell;

   overriding function Table_Get_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Local_Table_Column_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Local_Table_Row_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      return Local_Table_Get_Cell (Backend_State, H, Row, Column);
   end Table_Get_Cell;

   overriding procedure Table_Clear
     (Item : in out Native_Table) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Table_Clear_Rows (Backend_State, H);
   end Table_Clear;

   overriding function Table_Row_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Row_Count (Backend_State, H);
   end Table_Row_Count;

   overriding function Table_Column_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Column_Count (Backend_State, H);
   end Table_Column_Count;

   overriding procedure Table_Select_Row
     (Item : in out Native_Table;
      Row : Row_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Backend_State, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Selected_Row (Backend_State, H, Row);
   end Table_Select_Row;

   overriding function Table_Selected_Row
     (Item : in out Native_Table)
      return Row_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Get_Selected_Row (Backend_State, H);
   end Table_Selected_Row;

   overriding procedure Menu_Add_Separator
     (Item : in out Native_Menu) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Menu_Add_Separator (Backend_State, H);
   end Menu_Add_Separator;

   overriding procedure Dialog_Add_Response_Button
     (Item : in out Native_Dialog;
      Text : String;
      Result : Dialog_Result_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Dialog_Add_Response_Button (Backend_State, H, Text, Result);
   end Dialog_Add_Response_Button;

   overriding function Dialog_Run_Modal
     (Item : in out Native_Dialog)
      return Dialog_Result_Type is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      return Local_Dialog_Run_Modal (Backend_State, H);
   end Dialog_Run_Modal;

   overriding procedure Dialog_End_Modal
     (Item : in out Native_Dialog;
      Result : Dialog_Result_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Dialog_End_Modal (Backend_State, H, Result);
   end Dialog_End_Modal;

   overriding procedure Tab_Bar_Set_Selected
     (Item : in out Native_Tab_Bar;
      Index : Tab_Index) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Set_Tab_Selection (Get_Node (H).Native, Index);
      Arrange_Tabs (H);
      Check_Callback;
   end Tab_Bar_Set_Selected;

   overriding function Tab_Bar_Get_Selected
     (Item : in out Native_Tab_Bar)
      return Tab_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Tab_Selected (Get_Node (H).Native);
   end Tab_Bar_Get_Selected;

   type Concrete_Driver is new Driver_Type with null record;
   overriding procedure Driver_Set_Event_Callbacks
     (Driver : in out Concrete_Driver;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query);
   overriding procedure Dialog_Show_Message
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Text : String;
      Kind : Message_Kind_Type);
   overriding function Dialog_Confirm
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Text : String)
      return Boolean;
   overriding function Dialog_Select_File
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String)
      return String;
   overriding function Dialog_Select_Save_Path
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Default_Name : String)
      return String;
   overriding function Dialog_Select_Directory
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String)
      return String;
   overriding function Application_Create
     (Driver : in out Concrete_Driver)
      return Application_Type'Class;
   overriding function Window_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Application_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Window_Type'Class;
   overriding function Panel_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Expand : Boolean := True)
      return Panel_Type'Class;
   overriding function Button_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Click_Event : Event_Id)
      return Button_Type'Class;
   overriding function Label_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String)
      return Label_Type'Class;
   overriding function Entry_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Change_Event : Event_Id)
      return Entry_Type'Class;
   overriding function Checkbox_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Checked : Boolean;
      Change_Event : Event_Id)
      return Checkbox_Type'Class;
   overriding function Selector_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Selector_Type'Class;
   overriding function Table_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Select_Event, Activate_Event : Event_Id)
      return Table_Type'Class;
   overriding function Menu_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class)
      return Menu_Bar_Type'Class;
   overriding function Menu_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Menu_Bar_Type'Class;
      Text : String)
      return Menu_Type'Class;
   overriding function Menu_Item_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Menu_Type'Class;
      Text : String;
      Activate_Event : Event_Id)
      return Menu_Item_Type'Class;
   overriding function Dialog_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Dialog_Type'Class;
   overriding function Tab_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Tab_Bar_Type'Class;
   overriding function Tab_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Tab_Bar_Type'Class;
      Text : String)
      return Tab_Type'Class;

   overriding procedure Driver_Set_Event_Callbacks
     (Driver : in out Concrete_Driver;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is
      pragma Unreferenced (Driver);
   begin
      Emit_Event := Emit;
      In_Closing_Dialog := Belongs_To_Active_Dialog;
   end Driver_Set_Event_Callbacks;

   overriding procedure Dialog_Show_Message
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Text : String;
      Kind : Message_Kind_Type) is
      pragma Unreferenced (Driver);
      H : constant Object_Handle := Live_Handle (Parent);
   begin
      Check_Text (Title);
      Check_Text (Text);
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      declare
         Result : constant Dialog_Result_Type :=
           Local_Message_Dialog (Backend_State, H, Title, Text, Kind, False);
         pragma Unreferenced (Result);
      begin
         null;
      end;
   end Dialog_Show_Message;

   overriding function Dialog_Confirm
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Text : String)
      return Boolean is
      pragma Unreferenced (Driver);
      H : constant Object_Handle := Live_Handle (Parent);
   begin
      Check_Text (Title);
      Check_Text (Text);
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      return Local_Message_Dialog (Backend_State, H, Title, Text, Information, True) = Accepted;
   end Dialog_Confirm;

   overriding function Dialog_Select_File
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String)
      return String is
      pragma Unreferenced (Driver);
      H : constant Object_Handle := Live_Handle (Parent);
   begin
      Check_Text (Title);
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      return Local_File_Dialog (Backend_State, H, Title, "", Open_Mode);
   end Dialog_Select_File;

   overriding function Dialog_Select_Save_Path
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title, Default_Name : String)
      return String is
      pragma Unreferenced (Driver);
      H : constant Object_Handle := Live_Handle (Parent);
   begin
      Check_Text (Title);
      Check_Text (Default_Name);
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      return Local_File_Dialog (Backend_State, H, Title, Default_Name, Save_Mode);
   end Dialog_Select_Save_Path;

   overriding function Dialog_Select_Directory
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String)
      return String is
      pragma Unreferenced (Driver);
      H : constant Object_Handle := Live_Handle (Parent);
   begin
      Check_Text (Title);
      if Stop_Requested or else Modal_Active then
         raise Backend_Error with "Nested modal dialog";
      end if;
      return Local_File_Dialog (Backend_State, H, Title, "", Directory_Mode);
   end Dialog_Select_Directory;

   overriding function Application_Create
     (Driver : in out Concrete_Driver)
      return Application_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Application do
         Item.Handle := Create_Widget (Backend_State, Application, No_Handle, "", 0, 0, No_Event, No_Event);
      end return;
   end Application_Create;

   overriding function Window_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Application_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Window_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Title);
      return Item : Native_Window do
         Item.Handle := Create_Widget (Backend_State, Window, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
      end return;
   end Window_Create;

   overriding function Panel_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Expand : Boolean := True)
      return Panel_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Panel do
         Item.Handle := Create_Widget (Backend_State, Panel, Live_Handle (Parent), "", 0, 0, No_Event, No_Event, Expand => Expand);
      end return;
   end Panel_Create;

   overriding function Button_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Click_Event : Event_Id)
      return Button_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Button do
         Item.Handle := Create_Widget (Backend_State, Button, Live_Handle (Parent), Text, 0, 0, Click_Event, No_Event);
      end return;
   end Button_Create;

   overriding function Label_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String)
      return Label_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Label do
         Item.Handle := Create_Widget (Backend_State, Label, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
      end return;
   end Label_Create;

   overriding function Entry_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Change_Event : Event_Id)
      return Entry_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Entry do
         Item.Handle := Create_Widget (Backend_State, Text_Entry, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event);
      end return;
   end Entry_Create;

   overriding function Checkbox_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Text : String;
      Checked : Boolean;
      Change_Event : Event_Id)
      return Checkbox_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Checkbox do
         Item.Handle := Create_Widget (Backend_State, Checkbox, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event, Checked => Checked);
      end return;
   end Checkbox_Create;

   overriding function Selector_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Selector_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Selector do
         Item.Handle := Create_Widget (Backend_State, Selector, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
      end return;
   end Selector_Create;

   overriding function Table_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Select_Event, Activate_Event : Event_Id)
      return Table_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Table do
         Item.Handle := Create_Widget (Backend_State, Table, Live_Handle (Parent), "", 0, 0, Select_Event, Activate_Event);
      end return;
   end Table_Create;

   overriding function Menu_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class)
      return Menu_Bar_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Menu_Bar do
         Item.Handle := Create_Widget (Backend_State, Menu_Bar, Live_Handle (Parent), "", 0, 0, No_Event, No_Event);
      end return;
   end Menu_Bar_Create;

   overriding function Menu_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Menu_Bar_Type'Class;
      Text : String)
      return Menu_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Menu do
         Item.Handle := Create_Widget (Backend_State, Menu, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
      end return;
   end Menu_Create;

   overriding function Menu_Item_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Menu_Type'Class;
      Text : String;
      Activate_Event : Event_Id)
      return Menu_Item_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Menu_Item do
         Item.Handle := Create_Widget (Backend_State, Menu_Item, Live_Handle (Parent), Text, 0, 0, No_Event, Activate_Event);
      end return;
   end Menu_Item_Create;

   overriding function Dialog_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Dialog_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Title);
      return Item : Native_Dialog do
         Item.Handle := Create_Widget (Backend_State, Dialog, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
      end return;
   end Dialog_Create;

   overriding function Tab_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Tab_Bar_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Tab_Bar do
         Item.Handle := Create_Widget (Backend_State, Tab_Bar, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
      end return;
   end Tab_Bar_Create;

   overriding function Tab_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Tab_Bar_Type'Class;
      Text : String)
      return Tab_Type'Class is
      pragma Unreferenced (Driver);
   begin
      Check_Text (Text);
      return Item : Native_Tab do
         Item.Handle := Create_Widget (Backend_State, Tab, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
      end return;
   end Tab_Create;

   Selected_Driver : aliased Concrete_Driver;
   function Driver return not null access Driver_Type'Class is
     (Selected_Driver'Access);

end NAT.GUI.Backend.Win32;
