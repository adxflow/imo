with Interfaces;
with Interfaces.C;
with Interfaces.C.Strings;
with Ada.Exceptions;
with Ada.Strings.Unbounded;
with System;
package body NAT.GUI.Backend.WxWidgets is
   -- Native identities are private to this adapter.
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;

   -- Implementation-local widget classification.
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);

   Emit_Event : Event_Handler := null;
   package C renames Interfaces.C;
   -- Signed 64-bit event identifiers in the native long long ABI.
   subtype Native_Event_Id is Interfaces.Integer_64;
   use type C.int;
   use type C.Strings.chars_ptr;
   function Native_Menu_Add_Separator (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_menu_add_separator";
   function Native_Message_Dialog (Parent : C.int; Title, Text : C.char_array;
      Kind, Confirm : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_message_dialog";
   function Native_File_Dialog (Parent : C.int; Title, Name : C.char_array;
      Mode : C.int) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "nat_wx_file_dialog";
   function Native_Dialog_Add_Button (Handle : C.int; Text : C.char_array; Result : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_dialog_add_button";
   function Native_Show_Modal (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_show_modal";
   function Native_End_Modal (Handle, Result : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_end_modal";
   type Callback is access function (Event : Native_Event_Id) return C.int
     with Convention => C;
   function Native_Create (Kind, Parent : C.int; Text : C.Strings.chars_ptr;
      Width, Height : C.int; Event, Activate_Event : Native_Event_Id; Click : Callback; Expand : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_create";
   function Native_Destroy (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_destroy";
   function Native_Show (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_show";
   function Native_Begin_Update (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_begin_update";
   function Native_End_Update (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_end_update";
   function Native_Run (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_run";
   function Native_Stop (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_stop";

   function Native_Layout (Handle, Mode, Padding, Spacing, Columns : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_layout";
   function Native_Minimum_Size (Handle, Width, Height : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_minimum_size";
   function Native_Expansion (Handle, Horizontal, Vertical : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_expansion";
   function Native_Text_Alignment (Handle, Alignment : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_text_alignment";
   function Native_Button_Icon (Handle : C.int; Data : System.Address; Size : C.size_t) return C.int
     with Import, Convention => C, External_Name => "nat_wx_button_set_icon";
   function Native_Background (Handle, Red, Green, Blue : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_background";
   function Native_Foreground (Handle, Red, Green, Blue : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_foreground";
   function Native_Font_Size (Handle, Size : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_font_size";
   function Native_Font_Weight (Handle, Weight : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_font_weight";
   function Native_Set_Text (Handle : C.int; Text : C.Strings.chars_ptr) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_text";
   function Native_Get_Text (Handle : C.int) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "nat_wx_get_text";
   function Native_Set_Checked (Handle, Checked : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_checked";
   function Native_Is_Checked (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_is_checked";
   function Native_Add_Item (Handle : C.int; Text : C.Strings.chars_ptr) return C.int
     with Import, Convention => C, External_Name => "nat_wx_add_item";
   function Native_Clear_Items (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_clear_items";
   function Native_Set_Selected (Handle, Index : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_selected";
   function Native_Get_Selected (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_get_selected";
   function Native_Table_Column (Handle : C.int; Title : C.Strings.chars_ptr; Width : C.int; Click_Event : C.long_long) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_add_column";
   function Native_Table_Title (Handle, Column : C.int; Title : C.Strings.chars_ptr) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_title";
   function Native_Table_Width (Handle, Column, Width : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_width";
   function Native_Table_Add (Handle, Count : C.int; Cells : System.Address) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_add";
   function Native_Table_Clear (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_clear";
   function Native_Table_Select (Handle, Index : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_select";
   function Native_Table_Selected (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_selected";
   function Native_Table_Row_Background (Handle, Row, Red, Green, Blue : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_row_background";
   function Native_Table_Remove (Handle, Row : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_remove";
   function Native_Table_Set_Cell (Handle, Row, Column : C.int; Text : C.Strings.chars_ptr) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_set_cell";
   function Native_Table_Get_Cell (Handle, Row, Column : C.int) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "nat_wx_table_get_cell";
   function Native_Table_Row_Count (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_row_count";
   function Native_Table_Column_Count (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_column_count";
   Pending : Ada.Exceptions.Exception_Occurrence;
   Failed : Boolean := False;
   function Dispatch (Event : Native_Event_Id) return C.int with Convention => C;
   function Dispatch (Event : Native_Event_Id) return C.int is
   begin
      if Failed then return 0; end if;
      if Emit_Event /= null then Emit_Event.all (Event_Id (Event)); end if;
      return 1;
   exception
      when E : others =>
         Failed := True;
         Ada.Exceptions.Save_Occurrence (Pending, E);
         return 0;
   end Dispatch;

   type Native_State is null record;
   procedure Local_Driver_Set_Event_Callbacks
     (Driver : in out Native_State;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is
      pragma Unreferenced (Driver, Belongs_To_Active_Dialog);
   begin
      Emit_Event := Emit;
   end Local_Driver_Set_Event_Callbacks;

   -- Stable codes shared with Widget_Kind in nat_wx.cpp.
   function Native_Kind (Kind : Kind_Type) return C.int is
   begin
      case Kind is
         when Application => return 0;
         when Window => return 1;
         when Panel => return 2;
         when Button => return 3;
         when Label => return 4;
         when Text_Entry => return 5;
         when Checkbox => return 6;
         when Selector => return 7;
         when Table => return 8;
         when Menu_Bar => return 9;
         when Menu => return 10;
         when Menu_Item => return 11;
         when Dialog => return 12;
         when Tab_Bar => return 13;
         when Tab => return 14;
      end case;
   end Native_Kind;

   function Create_Widget (Driver : in out Native_State; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Checked : Boolean := False; Expand : Boolean := True) return Object_Handle is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      H : C.int;
   begin
      S := C.Strings.New_String (Text);
      -- The existing native C ABI uses the width slot for checkbox state.
      H := Native_Create (Native_Kind (Kind), C.int (Parent), S,
                          C.int (if Kind = Checkbox then Boolean'Pos (Checked) else Width),
                          C.int (Height), Native_Event_Id (Event), Native_Event_Id (Activate_Event),
                          Dispatch'Access, C.int (Boolean'Pos (Expand)));
      C.Strings.Free (S);
      if H <= 0 then raise Backend_Error with "wxWidgets create failed"; end if;
      return Handle_Type (H);
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Create_Widget;

   procedure Local_Object_Destroy (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Destroy (C.int (Handle)) = 0 then
         raise Backend_Error with "wxWidgets destroy failed";
      end if;
   end Local_Object_Destroy;

   procedure Local_Widget_Show (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Show (C.int (Handle)) = 0 then
         raise Backend_Error with "wxWidgets show failed";
      end if;
   end Local_Widget_Show;

   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
      Status : C.int;
   begin
      Failed := False;
      Status := Native_Run (C.int (Handle));
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
      if Status = 0 then raise Backend_Error with "wxWidgets run failed"; end if;
   end Local_Application_Run;

   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Stop (C.int (Handle)) = 0 then
         raise Backend_Error with "wxWidgets stop failed";
      end if;
   end Local_Application_Stop;

   procedure Local_Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
      Mode : Layout_Type; Padding, Spacing : Natural; Columns : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Layout (C.int (Handle), C.int (Layout_Type'Pos (Mode)),
                        C.int (Padding), C.int (Spacing), C.int (Columns)) = 0 then
         raise Backend_Error with "wxWidgets layout failed";
      end if;
   end Local_Container_Set_Layout;
   procedure Local_Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Background (C.int (Handle), C.int (Color.Red), C.int (Color.Green), C.int (Color.Blue)) = 0 then
         raise Backend_Error with "wxWidgets background failed";
      end if;
   end Local_Widget_Set_Background;
   procedure Local_Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Foreground (C.int (Handle), C.int (Color.Red), C.int (Color.Green), C.int (Color.Blue)) = 0 then
         raise Backend_Error with "wxWidgets foreground failed";
      end if;
   end Local_Widget_Set_Foreground;
   procedure Local_Widget_Set_Font_Size (Driver : in out Native_State; Handle : Object_Handle; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Font_Size (C.int (Handle), C.int (Size)) = 0 then
         raise Backend_Error with "wxWidgets font size failed";
      end if;
   end Local_Widget_Set_Font_Size;
   procedure Local_Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Object_Handle; Weight : Font_Weight_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Font_Weight (C.int (Handle), C.int (Font_Weight_Type'Pos (Weight))) = 0 then
         raise Backend_Error with "wxWidgets font weight failed";
      end if;
   end Local_Widget_Set_Font_Weight;

   procedure Set_Widget_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Set_Text (C.int (Handle), S);
      C.Strings.Free (S);
      if Status = 0 then raise Backend_Error with "wxWidgets label update failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Set_Widget_Text;
   procedure Local_Label_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Set_Widget_Text (Driver, Handle, Text);
   end Local_Label_Set_Text;
   procedure Local_Entry_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Set_Widget_Text (Driver, Handle, Text);
   end Local_Entry_Set_Text;
   function Get_Widget_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_Get_Text (C.int (Handle));
   begin
      if S = C.Strings.Null_Ptr then raise Backend_Error with "wxWidgets: Get_Text failed"; end if;
      return C.Strings.Value (S);
   end Get_Widget_Text;
   function Local_Label_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   function Local_Entry_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   procedure Local_Checkbox_Set_Checked (Driver : in out Native_State; Handle : Object_Handle; Checked : Boolean) is
      pragma Unreferenced (Driver);
   begin
      if Native_Set_Checked (C.int (Handle), C.int (Boolean'Pos (Checked))) = 0 then
         raise Backend_Error with "wxWidgets: Checkbox_Set_Checked failed";
      end if;
   end Local_Checkbox_Set_Checked;
   function Local_Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean is
      pragma Unreferenced (Driver);
      Status : constant C.int := Native_Is_Checked (C.int (Handle));
   begin
      if Status < 0 then raise Backend_Error with "wxWidgets: Checkbox_Is_Checked failed"; end if;
      return Status /= 0;
   end Local_Checkbox_Is_Checked;
   procedure Local_Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Add_Item (C.int (Handle), S);
      C.Strings.Free (S);
      if Status = 0 then raise Backend_Error with "wxWidgets selector append failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Local_Selector_Add_Item;
   procedure Local_Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Clear_Items (C.int (Handle)) = 0 then raise Backend_Error with "wxWidgets: Selector_Clear_Items failed"; end if;
   end Local_Selector_Clear_Items;
   procedure Set_Widget_Selection (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection) is
      pragma Unreferenced (Driver);
   begin
      if Native_Set_Selected (C.int (Handle), C.int (Index)) = 0 then
         raise Backend_Error with "Invalid selection index";
      end if;
   end Set_Widget_Selection;
   procedure Local_Selector_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection) is
   begin
      Set_Widget_Selection (Driver, Handle, Index);
   end Local_Selector_Set_Selected;
   procedure Local_Tab_Bar_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Tab_Index) is
   begin
      Set_Widget_Selection (Driver, Handle, Index);
   end Local_Tab_Bar_Set_Selected;
   function Get_Widget_Selection (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
      pragma Unreferenced (Driver);
      Status : constant C.int := Native_Get_Selected (C.int (Handle));
   begin
      if Status < 0 then raise Backend_Error with "wxWidgets: Get_Selected failed"; end if;
      return Natural (Status);
   end Get_Widget_Selection;
   function Local_Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Local_Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection is
     (Get_Widget_Selection (Driver, Handle));
   procedure Local_Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive; Click_Event : Event_Id) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Title);
      Status := Native_Table_Column (C.int (Handle), S, C.int (Width), C.long_long (Click_Event));
      C.Strings.Free (S);
      if Status = 0 then raise Backend_Error with "wxWidgets: Table_Add_Column failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Local_Table_Add_Column;
   procedure Local_Table_Set_Column_Title (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Title : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Title);
      Status := Native_Table_Title (C.int (Handle), C.int (Column - 1), S);
      C.Strings.Free (S);
      if Status = 0 then raise Backend_Error with "wxWidgets: Table_Set_Column_Title failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Local_Table_Set_Column_Title;
   procedure Local_Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Width (C.int (Handle), C.int (Column - 1), C.int (Width)) = 0 then
         raise Backend_Error with "wxWidgets: Table_Set_Column_Width failed";
      end if;
   end Local_Table_Set_Column_Width;
   procedure Local_Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array) is
      pragma Unreferenced (Driver);
      type Pointer_Array is array (Positive range <>) of aliased C.Strings.chars_ptr with Convention => C;
      Args : Pointer_Array (1 .. Cells'Length) := (others => C.Strings.Null_Ptr);
      Status : C.int;
      use Ada.Strings.Unbounded;
      procedure Free_Args is
      begin
         for Arg of Args loop
            if Arg /= C.Strings.Null_Ptr then C.Strings.Free (Arg); end if;
         end loop;
      end Free_Args;
   begin
      for I in Cells'Range loop
         Args (I - Cells'First + 1) := C.Strings.New_String (To_String (Cells (I)));
      end loop;
      Status := Native_Table_Add (C.int (Handle), C.int (Args'Length), Args (1)'Address);
      if Status = 0 then raise Backend_Error with "wx table append failed"; end if;
      Free_Args;
   exception
      when others => Free_Args; raise;
   end Local_Table_Add_Row;
   procedure Local_Table_Set_Row_Background
     (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Color : Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Row_Background (C.int (Handle), C.int (Row - 1),
           C.int (Color.Red), C.int (Color.Green), C.int (Color.Blue)) = 0 then
         raise Backend_Error with "wxWidgets: Table_Set_Row_Background failed";
      end if;
   end Local_Table_Set_Row_Background;
   procedure Local_Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Remove (C.int (Handle), C.int (Row - 1)) = 0 then
         raise Backend_Error with "wxWidgets: Table_Remove_Row failed";
      end if;
   end Local_Table_Remove_Row;
   procedure Local_Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Table_Set_Cell (C.int (Handle), C.int (Row - 1), C.int (Column - 1), S);
      C.Strings.Free (S);
      if Status = 0 then raise Backend_Error with "wxWidgets: Table_Set_Cell failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Local_Table_Set_Cell;
   function Local_Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_Table_Get_Cell (C.int (Handle), C.int (Row - 1), C.int (Column - 1));
   begin
      if S = C.Strings.Null_Ptr then raise Backend_Error with "wxWidgets: Table_Get_Cell failed"; end if;
      return C.Strings.Value (S);
   end Local_Table_Get_Cell;
   procedure Local_Table_Clear_Rows (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Clear (C.int (Handle)) = 0 then raise Backend_Error with "wxWidgets: Table_Clear_Rows failed"; end if;
   end Local_Table_Clear_Rows;
   procedure Local_Table_Set_Selected_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Selection) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Select (C.int (Handle), C.int (Row)) = 0 then
         raise Backend_Error with "wxWidgets: Table_Set_Selected_Row failed";
      end if;
   end Local_Table_Set_Selected_Row;
   function Local_Table_Get_Selected_Row (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection is
      pragma Unreferenced (Driver);
      Index : constant C.int := Native_Table_Selected (C.int (Handle));
   begin
      if Index < 0 then raise Backend_Error with "wxWidgets: Table_Get_Selected_Row failed"; end if;
      return Natural (Index);
   end Local_Table_Get_Selected_Row;
   function Local_Table_Row_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
      pragma Unreferenced (Driver);
      Count : constant C.int := Native_Table_Row_Count (C.int (Handle));
   begin
      if Count < 0 then raise Backend_Error with "wxWidgets: Table_Row_Count failed"; end if;
      return Natural (Count);
   end Local_Table_Row_Count;
   function Local_Table_Column_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
      pragma Unreferenced (Driver);
      Count : constant C.int := Native_Table_Column_Count (C.int (Handle));
   begin
      if Count < 0 then raise Backend_Error with "wxWidgets: Table_Column_Count failed"; end if;
      return Natural (Count);
   end Local_Table_Column_Count;
   Instance : aliased Native_State;

   procedure Local_Menu_Add_Separator (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Native_Menu_Add_Separator (C.int (Handle)) = 0 then
         raise Backend_Error with "wxWidgets menu separator failed";
      end if;
   end Local_Menu_Add_Separator;
   procedure Check_Modal_Failure is
   begin
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   end Check_Modal_Failure;

   function Modal_Result (Status : C.int) return Dialog_Result_Type is
   begin
      Check_Modal_Failure;
      case Status is
         when 0 => return Accepted;
         when 1 => return Cancelled;
         when others => raise Backend_Error with "wxWidgets dialog failed";
      end case;
   end Modal_Result;

   function Run_Message_Dialog (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type; Confirm : Boolean)
      return Dialog_Result_Type is
      pragma Unreferenced (Driver);
   begin
      return Modal_Result (Native_Message_Dialog (C.int (Parent), C.To_C (Title), C.To_C (Text),
         C.int (Message_Kind_Type'Pos (Kind)), C.int (Boolean'Pos (Confirm))));
   end Run_Message_Dialog;

   type File_Dialog_Mode is (Open_Mode, Save_Mode, Directory_Mode);

   function Run_File_Dialog (Driver : in out Native_State; Parent : Object_Handle;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_File_Dialog (C.int (Parent), C.To_C (Title),
         C.To_C (Default_Name), C.int (File_Dialog_Mode'Pos (Mode)));
   begin
      Check_Modal_Failure;
      if S = C.Strings.Null_Ptr then raise Backend_Error with "wxWidgets file dialog failed"; end if;
      return C.Strings.Value (S);
   end Run_File_Dialog;

   procedure Local_Dialog_Show_Message (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type) is
      Ignored : constant Dialog_Result_Type := Run_Message_Dialog (Driver, Parent, Title, Text, Kind, False);
      pragma Unreferenced (Ignored);
   begin
      null;
   end Local_Dialog_Show_Message;

   function Local_Dialog_Confirm (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String) return Boolean is
   begin
      return Run_Message_Dialog (Driver, Parent, Title, Text, Information, True) = Accepted;
   end Local_Dialog_Confirm;

   function Local_Dialog_Select_File (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
   begin
      return Run_File_Dialog (Driver, Parent, Title, "", Open_Mode);
   end Local_Dialog_Select_File;

   function Local_Dialog_Select_Save_Path (Driver : in out Native_State; Parent : Object_Handle;
      Title, Default_Name : String) return String is
   begin
      return Run_File_Dialog (Driver, Parent, Title, Default_Name, Save_Mode);
   end Local_Dialog_Select_Save_Path;

   function Local_Dialog_Select_Directory (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
   begin
      return Run_File_Dialog (Driver, Parent, Title, "", Directory_Mode);
   end Local_Dialog_Select_Directory;

   procedure Local_Dialog_Add_Response_Button (Driver : in out Native_State; Handle : Object_Handle;
      Text : String; Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Dialog_Add_Button (C.int (Handle), C.To_C (Text),
         C.int (Dialog_Result_Type'Pos (Result))) = 0 then
            raise Backend_Error with "wxWidgets: Dialog_Add_Response_Button failed";
         end if;
   end Local_Dialog_Add_Response_Button;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle) return Dialog_Result_Type is
      pragma Unreferenced (Driver);
   begin
      return Modal_Result (Native_Show_Modal (C.int (Handle)));
   end Local_Dialog_Run_Modal;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Object_Handle;
      Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_End_Modal (C.int (Handle), C.int (Dialog_Result_Type'Pos (Result))) = 0 then
         raise Backend_Error with "wxWidgets: Dialog_End_Modal failed";
      end if;
   end Local_Dialog_End_Modal;
   procedure Local_Widget_Set_Minimum_Size
     (Handle : Object_Handle; Width, Height : Natural) is
   begin
      if Native_Minimum_Size (C.int (Handle), C.int (Width), C.int (Height)) = 0 then
         raise Backend_Error with "wxWidgets minimum size failed";
      end if;
   end Local_Widget_Set_Minimum_Size;

   procedure Local_Widget_Set_Expansion
     (Handle : Object_Handle; Horizontal, Vertical : Boolean) is
   begin
      if Native_Expansion (C.int (Handle), C.int (Boolean'Pos (Horizontal)),
                           C.int (Boolean'Pos (Vertical))) = 0 then
         raise Backend_Error with "wxWidgets expansion failed";
      end if;
   end Local_Widget_Set_Expansion;

   procedure Local_Set_Text_Alignment
     (Handle : Object_Handle; Alignment : Text_Alignment_Type) is
   begin
      if Native_Text_Alignment
        (C.int (Handle), C.int (Text_Alignment_Type'Pos (Alignment))) = 0
      then
         raise Backend_Error with "wxWidgets text alignment failed";
      end if;
   end Local_Set_Text_Alignment;

   procedure Local_Button_Set_Icon
     (Handle : Object_Handle; Data : Ada.Streams.Stream_Element_Array) is
      Buffer : constant System.Address :=
        (if Data'Length = 0 then System.Null_Address else Data (Data'First)'Address);
   begin
      if Native_Button_Icon (C.int (Handle), Buffer, C.size_t (Data'Length)) = 0 then
         raise Backend_Error with "wxWidgets: invalid PNG icon or bitmap allocation failed";
      end if;
   end Local_Button_Set_Icon;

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
         Local_Object_Destroy (Instance, Item.Handle);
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
      Local_Widget_Show (Instance, H);
   end Widget_Show;

   overriding procedure Widget_Set_Background
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Background (Instance, H, Color);
   end Widget_Set_Background;

   overriding procedure Widget_Set_Foreground
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Foreground (Instance, H, Color);
   end Widget_Set_Foreground;

   overriding procedure Widget_Set_Font_Size
     (Item : in out Native_Widget;
      Size : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Font_Size (Instance, H, Size);
   end Widget_Set_Font_Size;

   overriding procedure Widget_Set_Font_Weight
     (Item : in out Native_Widget;
      Weight : Font_Weight_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Font_Weight (Instance, H, Weight);
   end Widget_Set_Font_Weight;

   overriding procedure Widget_Set_Minimum_Size
     (Item : in out Native_Widget;
      Width, Height : Natural) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Widget_Set_Minimum_Size (H, Width, Height);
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
      Local_Container_Set_Layout (Instance, H, Mode, Padding, Spacing, Columns);
   end Container_Set_Layout;

   overriding procedure Application_Run
     (Item : in out Native_Application) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Application_Run (Instance, H);
   end Application_Run;

   overriding procedure Application_Stop
     (Item : in out Native_Application) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Application_Stop (Instance, H);
   end Application_Stop;

   overriding procedure Window_Begin_Update (Item : in out Native_Window) is
   begin
      if Native_Begin_Update (C.int (Live_Handle (Item))) = 0 then
         raise Backend_Error with "wxWidgets: begin update failed";
      end if;
   end Window_Begin_Update;

   overriding procedure Window_End_Update (Item : in out Native_Window) is
   begin
      if Native_End_Update (C.int (Live_Handle (Item))) = 0 then
         raise Backend_Error with "wxWidgets: end update failed";
      end if;
   end Window_End_Update;

   overriding procedure Button_Set_Text_Alignment
     (Item : in out Native_Button;
      Alignment : Text_Alignment_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Set_Text_Alignment (H, Alignment);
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
      Local_Label_Set_Text (Instance, H, Text);
   end Label_Set_Text;

   overriding function Label_Get_Text
     (Item : in out Native_Label)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Label_Get_Text (Instance, H);
   end Label_Get_Text;

   overriding procedure Label_Set_Text_Alignment
     (Item : in out Native_Label;
      Alignment : Text_Alignment_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Set_Text_Alignment (H, Alignment);
   end Label_Set_Text_Alignment;

   overriding procedure Entry_Set_Text
     (Item : in out Native_Entry;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Entry_Set_Text (Instance, H, Text);
   end Entry_Set_Text;

   overriding function Entry_Get_Text
     (Item : in out Native_Entry)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Entry_Get_Text (Instance, H);
   end Entry_Get_Text;

   overriding procedure Checkbox_Set_Checked
     (Item : in out Native_Checkbox;
      Checked : Boolean) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Checkbox_Set_Checked (Instance, H, Checked);
   end Checkbox_Set_Checked;

   overriding function Checkbox_Is_Checked
     (Item : in out Native_Checkbox)
      return Boolean is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Checkbox_Is_Checked (Instance, H);
   end Checkbox_Is_Checked;

   overriding procedure Selector_Add_Item
     (Item : in out Native_Selector;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Selector_Add_Item (Instance, H, Text);
   end Selector_Add_Item;

   overriding procedure Selector_Clear
     (Item : in out Native_Selector) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Selector_Clear_Items (Instance, H);
   end Selector_Clear;

   overriding procedure Selector_Set_Selected
     (Item : in out Native_Selector;
      Index : Item_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Selector_Set_Selected (Instance, H, Index);
   end Selector_Set_Selected;

   overriding function Selector_Get_Selected
     (Item : in out Native_Selector)
      return Item_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Selector_Get_Selected (Instance, H);
   end Selector_Get_Selected;

   overriding procedure Table_Add_Column
     (Item : in out Native_Table;
      Title : String;
      Width : Positive;
      Click_Event : Event_Id) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Local_Table_Row_Count (Instance, H) /= 0 then
         raise Backend_Error with "Table is not empty";
      end if;
      Local_Table_Add_Column (Instance, H, Title, Width, Click_Event);
   end Table_Add_Column;

   overriding procedure Table_Set_Column_Title
     (Item : in out Native_Table;
      Column : Column_Index;
      Title : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Column > Local_Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Local_Table_Set_Column_Title (Instance, H, Column, Title);
   end Table_Set_Column_Title;

   overriding procedure Table_Set_Column_Width
     (Item : in out Native_Table;
      Column : Column_Index;
      Width : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Local_Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Local_Table_Set_Column_Width (Instance, H, Column, Width);
   end Table_Set_Column_Width;

   overriding procedure Table_Add_Row
     (Item : in out Native_Table;
      Cells : Cell_Array) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Cells'Length = 0 or else Cells'Length /= Local_Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid cell count";
      end if;
      for Cell of Cells loop
         Check_Text (Ada.Strings.Unbounded.To_String (Cell));
      end loop;
      Local_Table_Add_Row (Instance, H, Cells);
   end Table_Add_Row;

   overriding procedure Table_Set_Row_Background
     (Item : in out Native_Table;
      Row : Row_Index;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Row_Background (Instance, H, Row, Color);
   end Table_Set_Row_Background;

   overriding procedure Table_Remove_Row
     (Item : in out Native_Table;
      Row : Row_Index) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Remove_Row (Instance, H, Row);
   end Table_Remove_Row;

   overriding procedure Table_Set_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      if Column > Local_Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Local_Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Cell (Instance, H, Row, Column, Text);
   end Table_Set_Cell;

   overriding function Table_Get_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Local_Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Local_Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      return Local_Table_Get_Cell (Instance, H, Row, Column);
   end Table_Get_Cell;

   overriding procedure Table_Clear
     (Item : in out Native_Table) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Table_Clear_Rows (Instance, H);
   end Table_Clear;

   overriding function Table_Row_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Row_Count (Instance, H);
   end Table_Row_Count;

   overriding function Table_Column_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Column_Count (Instance, H);
   end Table_Column_Count;

   overriding procedure Table_Select_Row
     (Item : in out Native_Table;
      Row : Row_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Local_Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Local_Table_Set_Selected_Row (Instance, H, Row);
   end Table_Select_Row;

   overriding function Table_Selected_Row
     (Item : in out Native_Table)
      return Row_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Table_Get_Selected_Row (Instance, H);
   end Table_Selected_Row;

   overriding procedure Menu_Add_Separator
     (Item : in out Native_Menu) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Menu_Add_Separator (Instance, H);
   end Menu_Add_Separator;

   overriding procedure Dialog_Add_Response_Button
     (Item : in out Native_Dialog;
      Text : String;
      Result : Dialog_Result_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Local_Dialog_Add_Response_Button (Instance, H, Text, Result);
   end Dialog_Add_Response_Button;

   overriding function Dialog_Run_Modal
     (Item : in out Native_Dialog)
      return Dialog_Result_Type is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Dialog_Run_Modal (Instance, H);
   end Dialog_Run_Modal;

   overriding procedure Dialog_End_Modal
     (Item : in out Native_Dialog;
      Result : Dialog_Result_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Dialog_End_Modal (Instance, H, Result);
   end Dialog_End_Modal;

   overriding procedure Tab_Bar_Set_Selected
     (Item : in out Native_Tab_Bar;
      Index : Tab_Index) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Tab_Bar_Set_Selected (Instance, H, Index);
   end Tab_Bar_Set_Selected;

   overriding function Tab_Bar_Get_Selected
     (Item : in out Native_Tab_Bar)
      return Tab_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Local_Tab_Bar_Get_Selected (Instance, H);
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
      Local_Driver_Set_Event_Callbacks (Instance, Emit, Belongs_To_Active_Dialog);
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
      Local_Dialog_Show_Message (Instance, H, Title, Text, Kind);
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
      return Local_Dialog_Confirm (Instance, H, Title, Text);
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
      return Local_Dialog_Select_File (Instance, H, Title);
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
      return Local_Dialog_Select_Save_Path (Instance, H, Title, Default_Name);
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
      return Local_Dialog_Select_Directory (Instance, H, Title);
   end Dialog_Select_Directory;

   overriding function Application_Create
     (Driver : in out Concrete_Driver)
      return Application_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Application do
         Item.Handle := Create_Widget (Instance, Application, No_Handle, "", 0, 0, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Window, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Panel, Live_Handle (Parent), "", 0, 0, No_Event, No_Event, Expand => Expand);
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
         Item.Handle := Create_Widget (Instance, Button, Live_Handle (Parent), Text, 0, 0, Click_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Label, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Text_Entry, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Checkbox, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event, Checked => Checked);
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
         Item.Handle := Create_Widget (Instance, Selector, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Table, Live_Handle (Parent), "", 0, 0, Select_Event, Activate_Event);
      end return;
   end Table_Create;

   overriding function Menu_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class)
      return Menu_Bar_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Menu_Bar do
         Item.Handle := Create_Widget (Instance, Menu_Bar, Live_Handle (Parent), "", 0, 0, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Menu, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Menu_Item, Live_Handle (Parent), Text, 0, 0, No_Event, Activate_Event);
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
         Item.Handle := Create_Widget (Instance, Dialog, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Tab_Bar, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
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
         Item.Handle := Create_Widget (Instance, Tab, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
      end return;
   end Tab_Create;

   Selected_Driver : aliased Concrete_Driver;
   function Driver return not null access Driver_Type'Class is
     (Selected_Driver'Access);

end NAT.GUI.Backend.WxWidgets;
