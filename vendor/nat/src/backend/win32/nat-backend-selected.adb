with Ada.Containers.Vectors;
with Ada.Exceptions;
with Ada.Strings.UTF_Encoding.Conversions;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.Core.Lifetime;

package body NAT.Backend.Selected is
   -- Windows x64 uses the C ABI for Win32 calls and callbacks.
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   package UTF renames Ada.Strings.UTF_Encoding.Conversions;
   subtype HWND is System.Address;
   subtype Word is SSE.Integer_Address;
   use type C.int;
   use type C.long;
   use type C.unsigned;
   use type C.unsigned_short;
   use type SSE.Integer_Address;
   use type System.Address;
   use type Layout.Layout_Type;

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
   function Stock_Object (Index : C.int) return System.Address
     with Import, Convention => C, External_Name => "GetStockObject";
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
   WM_Close   : constant C.unsigned := 16#0010#;
   WM_Setfont : constant C.unsigned := 16#0030#;
   WM_Command : constant C.unsigned := 16#0111#;
   WS_Child         : constant C.unsigned := 16#4000_0000#;
   WS_Visible       : constant C.unsigned := 16#1000_0000#;
   WS_Clipchildren  : constant C.unsigned := 16#0200_0000#;
   WS_Tabstop       : constant C.unsigned := 16#0001_0000#;
   WS_Overlapped    : constant C.unsigned := 16#00CF_0000#;
   WS_Ex_Clientedge : constant C.unsigned := 16#0000_0200#;
   ES_Autohscroll   : constant C.unsigned := 16#0080#;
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
      Event : Event_Id := No_Event;
      Orientation : Layout.Layout_Type := Layout.Vertical;
      Padding, Spacing : Natural := 4;
      Expand : Boolean := True;
   end record;
   package Node_Vectors is new Ada.Containers.Vectors (Positive, Node);
   package Event_Vectors is new Ada.Containers.Vectors (Positive, Event_Id);
   Nodes : Node_Vectors.Vector;
   Events : Event_Vectors.Vector;
   Next_Handle : Handle_Type := No_Handle;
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
            if Nodes (I).Native = Target then return I; end if;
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

   procedure Check_Callback is
   begin
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   end Check_Callback;

   -- First milestone: box layout only. Native frame WM_SIZE relayouts the tree.
   procedure Arrange (Handle : Handle_Type) is
      P : constant Node := Get_Node (Handle);
      Area : aliased Rect;
      Count, Flexible, Fixed, Remaining, Position : Integer := 0;
      W, H, Size : Integer;
      Vertical : constant Boolean := P.Orientation = Layout.Vertical;
      Ignored : C.int;
      pragma Unreferenced (Ignored);

      function Preferred (Item : Node) return Integer is
      begin
         case Item.Kind is
            when Label => return (if Vertical then 24 else 120);
            when Text_Entry => return (if Vertical then 30 else 180);
            when Button => return (if Vertical then 32 else 120);
            when others => return 80;
         end case;
      end Preferred;
   begin
      if P.Kind not in Window | Panel then return; end if;
      if Client_Rect (P.Native, Area'Access) = 0 then return; end if;
      W := Integer'Max (0, Integer (Area.Right - Area.Left) - 2 * P.Padding);
      H := Integer'Max (0, Integer (Area.Bottom - Area.Top) - 2 * P.Padding);
      for Child of Nodes loop
         if Child.Parent = Handle then
            Count := Count + 1;
            if Child.Kind = Panel and then Child.Expand then
               Flexible := Flexible + 1;
            else
               Fixed := Fixed + Preferred (Child);
            end if;
         end if;
      end loop;
      Remaining := Integer'Max (0, (if Vertical then H else W) - Fixed
                                 - Integer'Max (0, Count - 1) * P.Spacing);
      Position := P.Padding;
      for Child of Nodes loop
         if Child.Parent = Handle then
            Size := (if Child.Kind = Panel and then Child.Expand
                     then Remaining / Integer'Max (1, Flexible)
                     else Preferred (Child));
            if Vertical then
               Ignored := Move_Window (Child.Native, C.int (P.Padding), C.int (Position),
                                       C.int (W), C.int (Size), 1);
            else
               Ignored := Move_Window (Child.Native, C.int (Position), C.int (P.Padding),
                                       C.int (Size), C.int (H), 1);
            end if;
            if Child.Kind = Panel then Arrange (Child.Handle); end if;
            Position := Position + Size + P.Spacing;
         end if;
      end loop;
   end Arrange;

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
            if I /= 0 and then Nodes (I).Kind = Window then
               Arrange (Nodes (I).Handle);
            end if;
         when WM_Command =>
            -- Capture the core event identity before leaving the native
            -- callback. Application code is dispatched later by Run.
            if Running and then not Silent then
               I := Find_Native (SSE.To_Address (L_Param));
               Notification := (W_Param / 16#1_0000#) and 16#FFFF#;
               if I /= 0 and then Nodes (I).Event /= No_Event
                 and then ((Nodes (I).Kind = Button and then Notification = BN_Clicked)
                   or else (Nodes (I).Kind = Text_Entry and then Notification = EN_Change))
               then
                  Events.Append (Nodes (I).Event);
               end if;
            end if;
            return 0;
         when WM_Close =>
            I := Find_Native (Target);
            if I /= 0 and then Nodes (I).Kind = Window then
               -- Core owns native destruction; closing only hides the frame.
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
   begin
      if Registered then return; end if;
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
         if Item.Kind = Window and then Is_Window_Visible (Item.Native) /= 0 then
            return True;
         end if;
      end loop;
      return False;
   end Any_Visible_Window;

   type Win32_Driver is new Driver_Type with null record;
   overriding function Create (Driver : in out Win32_Driver; Kind : Kind_Type;
                    Parent : Handle_Type; Text : String;
                    Width, Height : Natural; Event, Activate_Event : Event_Id;
                    Expand : Boolean := True) return Handle_Type;
   overriding procedure Destroy (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Show (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Run (Driver : in out Win32_Driver; Handle : Handle_Type);
   overriding procedure Set_Layout (Driver : in out Win32_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural);
   overriding procedure Set_Background (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Foreground (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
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
      pragma Unreferenced (Driver, Activate_Event);
      Native : HWND := System.Null_Address;
      Parent_Window : HWND := System.Null_Address;
      Text_Buffer : aliased constant C.wchar_array := C.To_C (UTF.Convert (Text));
      Class_Buffer : aliased constant C.wchar_array := C.To_C
        (Wide_String'(case Kind is
           when Button => "BUTTON", when Label => "STATIC",
           when Text_Entry => "EDIT", when others => "NAT.Win32"));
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
         elsif Kind in Panel | Label | Button | Text_Entry then
            Parent_Window := P.Native;
            case Kind is
               when Panel => Style := Style or WS_Clipchildren;
               when Button => Style := Style or WS_Tabstop;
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
         if Kind in Label | Button | Text_Entry then
            Ignored := Send_Message (Native, WM_Setfont,
                                     SSE.To_Integer (Stock_Object (17)), 1);
         end if;
         Check_Callback;
      end if;
      Next_Handle := Next_Handle + 1;
      Id := Next_Handle;
      Nodes.Append (Node'(Handle => Id, Parent => Parent, Kind => Kind,
                          Native => Native, Event => Event, Expand => Expand, others => <>));
      return Id;
   exception
      when others =>
         Silent := Previous_Silent;
         if Native /= System.Null_Address then Cleanup := Destroy_Window (Native); end if;
         raise;
   end Create;

   overriding procedure Destroy (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      I : constant Natural := Find (Handle);
      Item : constant Node := Get_Node (Handle);
   begin
      if Item.Kind = Application then
         if Running then raise GUI_Error with "Win32 application is running"; end if;
         Events.Clear;
      elsif Destroy_Window (Item.Native) = 0 then
         raise GUI_Error with "DestroyWindow failed";
      end if;
      Nodes.Delete (I);
   end Destroy;

   overriding procedure Show (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Item : constant Node := Get_Node (Handle);
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Item.Native = System.Null_Address then raise GUI_Error; end if;
      Arrange (Handle);
      Ignored := Show_Window (Item.Native, SW_Show);
      Check_Callback;
   end Show;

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
      pragma Unreferenced (Driver, Columns);
      I : constant Natural := Find (Handle);
   begin
      if I = 0 then raise GUI_Error; end if;
      if Nodes (I).Kind /= Panel or else Mode = Layout.Grid then
         raise GUI_Error with "Win32 preview: only vertical/horizontal panel layouts";
      end if;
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

   overriding procedure Set_Background (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver, Handle, Color);
   begin
      raise GUI_Error with "Win32 preview: Set_Background not implemented";
   end Set_Background;

   overriding procedure Set_Foreground (Driver : in out Win32_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver, Handle, Color);
   begin
      raise GUI_Error with "Win32 preview: Set_Foreground not implemented";
   end Set_Foreground;

   overriding procedure Set_Font_Size (Driver : in out Win32_Driver; Handle : Handle_Type; Size : Positive) is
      pragma Unreferenced (Driver, Handle, Size);
   begin
      raise GUI_Error with "Win32 preview: Set_Font_Size not implemented";
   end Set_Font_Size;

   overriding procedure Set_Font_Weight (Driver : in out Win32_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is
      pragma Unreferenced (Driver, Handle, Weight);
   begin
      raise GUI_Error with "Win32 preview: Set_Font_Weight not implemented";
   end Set_Font_Weight;

   overriding procedure Set_Checked (Driver : in out Win32_Driver; Handle : Handle_Type; Checked : Boolean) is
      pragma Unreferenced (Driver, Handle, Checked);
   begin
      raise GUI_Error with "Win32 preview: Set_Checked not implemented";
   end Set_Checked;

   overriding function Is_Checked (Driver : in out Win32_Driver; Handle : Handle_Type) return Boolean is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Is_Checked not implemented");
   end Is_Checked;

   overriding procedure Add_Item (Driver : in out Win32_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver, Handle, Text);
   begin
      raise GUI_Error with "Win32 preview: Add_Item not implemented";
   end Add_Item;

   overriding procedure Clear_Items (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver, Handle);
   begin
      raise GUI_Error with "Win32 preview: Clear_Items not implemented";
   end Clear_Items;

   overriding procedure Set_Selected (Driver : in out Win32_Driver; Handle : Handle_Type; Index : Natural) is
      pragma Unreferenced (Driver, Handle, Index);
   begin
      raise GUI_Error with "Win32 preview: Set_Selected not implemented";
   end Set_Selected;

   overriding function Get_Selected (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Get_Selected not implemented");
   end Get_Selected;

   overriding procedure Table_Add_Column (Driver : in out Win32_Driver; Handle : Handle_Type; Title : String; Width : Positive) is
      pragma Unreferenced (Driver, Handle, Title, Width);
   begin
      raise GUI_Error with "Win32 preview: Table_Add_Column not implemented";
   end Table_Add_Column;

   overriding procedure Table_Set_Column_Width (Driver : in out Win32_Driver; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver, Handle, Column, Width);
   begin
      raise GUI_Error with "Win32 preview: Table_Set_Column_Width not implemented";
   end Table_Set_Column_Width;

   overriding procedure Table_Add_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array) is
      pragma Unreferenced (Driver, Handle, Cells);
   begin
      raise GUI_Error with "Win32 preview: Table_Add_Row not implemented";
   end Table_Add_Row;

   overriding procedure Table_Remove_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Positive) is
      pragma Unreferenced (Driver, Handle, Row);
   begin
      raise GUI_Error with "Win32 preview: Table_Remove_Row not implemented";
   end Table_Remove_Row;

   overriding procedure Table_Set_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String) is
      pragma Unreferenced (Driver, Handle, Row, Column, Text);
   begin
      raise GUI_Error with "Win32 preview: Table_Set_Cell not implemented";
   end Table_Set_Cell;

   overriding function Table_Get_Cell (Driver : in out Win32_Driver; Handle : Handle_Type; Row, Column : Positive) return String is
      pragma Unreferenced (Driver, Handle, Row, Column);
   begin
      return (raise GUI_Error with "Win32 preview: Table_Get_Cell not implemented");
   end Table_Get_Cell;

   overriding procedure Table_Clear (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver, Handle);
   begin
      raise GUI_Error with "Win32 preview: Table_Clear not implemented";
   end Table_Clear;

   overriding function Table_Row_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Table_Row_Count not implemented");
   end Table_Row_Count;

   overriding function Table_Column_Count (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Table_Column_Count not implemented");
   end Table_Column_Count;

   overriding procedure Table_Select_Row (Driver : in out Win32_Driver; Handle : Handle_Type; Row : Natural) is
      pragma Unreferenced (Driver, Handle, Row);
   begin
      raise GUI_Error with "Win32 preview: Table_Select_Row not implemented";
   end Table_Select_Row;

   overriding function Table_Selected_Row (Driver : in out Win32_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver, Handle);
   begin
      return (raise GUI_Error with "Win32 preview: Table_Selected_Row not implemented");
   end Table_Selected_Row;

   overriding procedure Menu_Add_Separator (Driver : in out Win32_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver, Handle);
   begin
      raise GUI_Error with "Win32 preview: Menu_Add_Separator not implemented";
   end Menu_Add_Separator;

   overriding function Message_Dialog (Driver : in out Win32_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver, Parent, Title, Text, Kind, Confirm);
   begin
      return (raise GUI_Error with "Win32 preview: Message_Dialog not implemented");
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
