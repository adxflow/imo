with Interfaces.C;
with Interfaces.C.Strings;
with Ada.Exceptions;
with NAT.Core.Lifetime;
with Ada.Strings.Unbounded;
with System;
package body NAT.Backend.Selected is
   package C renames Interfaces.C;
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
   type Callback is access function (Event : C.long_long) return C.int
     with Convention => C;
   function Native_Create (Kind, Parent : C.int; Text : C.Strings.chars_ptr;
      Width, Height : C.int; Event, Activate_Event : C.long_long; Click : Callback; Expand : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_create";
   function Native_Destroy (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_destroy";
   function Native_Show (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_show";
   function Native_Run (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_run";
   function Native_Begin_Update (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_begin_update";
   function Native_End_Update (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_end_update";

   function Native_Layout (Handle, Mode, Padding, Spacing, Columns : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_layout";
   function Native_Background (Handle, Red, Green, Blue : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_background";
   function Native_Foreground (Handle, Red, Green, Blue : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_foreground";
   function Native_Font_Size (Handle, Size : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_font_size";
   function Native_Font_Weight (Handle, Weight : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_font_weight";
   function Native_Style (Handle : C.int; Rule : C.char_array) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_native_style";
   function Native_Left_Aligned (Handle : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_left_aligned";
   function Native_Minimum_Size (Handle, Width, Height : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_set_minimum_size";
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
   function Native_Table_Column (Handle : C.int; Title : C.Strings.chars_ptr; Width : C.int) return C.int
     with Import, Convention => C, External_Name => "nat_wx_table_add_column";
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
   function Dispatch (Event : C.long_long) return C.int with Convention => C;
   function Dispatch (Event : C.long_long) return C.int is
   begin
      if Failed then return 0; end if;
      NAT.Core.Lifetime.Dispatch_Click (Event_Id (Event));
      return 1;
   exception
      when E : others =>
         Failed := True;
         Ada.Exceptions.Save_Occurrence (Pending, E);
         return 0;
   end Dispatch;

   type Wx_Driver is new Driver_Type with null record;
   overriding function Message_Dialog (Driver : in out Wx_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type;
   overriding function File_Dialog (Driver : in out Wx_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String;
   overriding procedure Dialog_Add_Button (Driver : in out Wx_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type);
   overriding function Show_Modal (Driver : in out Wx_Driver; Handle : Handle_Type) return Dialogs.Dialog_Result_Type;
   overriding procedure End_Modal (Driver : in out Wx_Driver; Handle : Handle_Type; Result : Dialogs.Dialog_Result_Type);
   overriding procedure Menu_Add_Separator (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Table_Add_Column (Driver : in out Wx_Driver; Handle : Handle_Type; Title : String; Width : Positive);
   overriding procedure Table_Set_Column_Width (Driver : in out Wx_Driver; Handle : Handle_Type; Column, Width : Positive);
   overriding procedure Table_Add_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array);
   overriding procedure Table_Remove_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Row : Positive);
   overriding procedure Table_Set_Cell (Driver : in out Wx_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String);
   overriding function Table_Get_Cell (Driver : in out Wx_Driver; Handle : Handle_Type; Row, Column : Positive) return String;
   overriding procedure Table_Clear (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding function Table_Row_Count (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural;
   overriding function Table_Column_Count (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Table_Select_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Row : Natural);
   overriding function Table_Selected_Row (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Add_Item (Driver : in out Wx_Driver; Handle : Handle_Type; Text : String);
   overriding procedure Clear_Items (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Set_Selected (Driver : in out Wx_Driver; Handle : Handle_Type; Index : Natural);
   overriding function Get_Selected (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Set_Checked (Driver : in out Wx_Driver; Handle : Handle_Type; Checked : Boolean);
   overriding function Is_Checked (Driver : in out Wx_Driver; Handle : Handle_Type) return Boolean;

   overriding procedure Set_Text (Driver : in out Wx_Driver; Handle : Handle_Type; Text : String);
   overriding function Get_Text (Driver : in out Wx_Driver; Handle : Handle_Type) return String;

   overriding procedure Set_Background (Driver : in out Wx_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Foreground (Driver : in out Wx_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Font_Size (Driver : in out Wx_Driver; Handle : Handle_Type; Size : Positive);
   overriding procedure Set_Font_Weight (Driver : in out Wx_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type);
   overriding procedure Set_Native_Style (Driver : in out Wx_Driver; Handle : Handle_Type; Rule : String);
   overriding procedure Set_Left_Aligned (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Set_Minimum_Size (Driver : in out Wx_Driver; Handle : Handle_Type; Width, Height : Natural);
   overriding procedure Set_Layout (Driver : in out Wx_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural);
   overriding function Create (Driver : in out Wx_Driver; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type;
   overriding procedure Destroy (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Show (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Run (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure Begin_Update (Driver : in out Wx_Driver; Handle : Handle_Type);
   overriding procedure End_Update (Driver : in out Wx_Driver; Handle : Handle_Type);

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

   overriding function Create (Driver : in out Wx_Driver; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      H : C.int;
   begin
      S := C.Strings.New_String (Text);
      H := Native_Create (Native_Kind (Kind), C.int (Parent), S,
                          C.int (Width), C.int (Height), C.long_long (Event), C.long_long (Activate_Event),
                          Dispatch'Access, C.int (Boolean'Pos (Expand)));
      C.Strings.Free (S);
      if H <= 0 then raise GUI_Error with "wxWidgets create failed"; end if;
      return Handle_Type (H);
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Create;

   overriding procedure Destroy (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Destroy (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets destroy failed";
      end if;
   end Destroy;

   overriding procedure Show (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Show (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets show failed";
      end if;
   end Show;

   overriding procedure Run (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Status : C.int;
   begin
      Failed := False;
      Status := Native_Run (C.int (Handle));
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
      if Status = 0 then raise GUI_Error with "wxWidgets run failed"; end if;
   end Run;

   overriding procedure Begin_Update (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Begin_Update (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets begin update failed";
      end if;
   end Begin_Update;

   overriding procedure End_Update (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_End_Update (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets end update failed";
      end if;
   end End_Update;

   overriding procedure Set_Layout (Driver : in out Wx_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural) is
      pragma Unreferenced (Driver);
   begin
      if Native_Layout (C.int (Handle), C.int (Layout.Layout_Type'Pos (Mode)),
                        C.int (Padding), C.int (Spacing), C.int (Columns)) = 0 then
         raise GUI_Error with "wxWidgets layout failed";
      end if;
   end Set_Layout;
   overriding procedure Set_Background (Driver : in out Wx_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Background (C.int (Handle), C.int (Color.Red), C.int (Color.Green), C.int (Color.Blue)) = 0 then
         raise GUI_Error with "wxWidgets background failed";
      end if;
   end Set_Background;
   overriding procedure Set_Foreground (Driver : in out Wx_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Foreground (C.int (Handle), C.int (Color.Red), C.int (Color.Green), C.int (Color.Blue)) = 0 then
         raise GUI_Error with "wxWidgets foreground failed";
      end if;
   end Set_Foreground;
   overriding procedure Set_Font_Size (Driver : in out Wx_Driver; Handle : Handle_Type; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Font_Size (C.int (Handle), C.int (Size)) = 0 then
         raise GUI_Error with "wxWidgets font size failed";
      end if;
   end Set_Font_Size;
   overriding procedure Set_Font_Weight (Driver : in out Wx_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Font_Weight (C.int (Handle), C.int (Styles.Font_Weight_Type'Pos (Weight))) = 0 then
         raise GUI_Error with "wxWidgets font weight failed";
      end if;
   end Set_Font_Weight;

   overriding procedure Set_Native_Style (Driver : in out Wx_Driver; Handle : Handle_Type; Rule : String) is
      pragma Unreferenced (Driver);
   begin
      if Native_Style (C.int (Handle), C.To_C (Rule)) = 0 then
         raise GUI_Error with "wxWidgets native style failed";
      end if;
   end Set_Native_Style;

   overriding procedure Set_Left_Aligned (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Left_Aligned (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets alignment failed";
      end if;
   end Set_Left_Aligned;

   overriding procedure Set_Minimum_Size (Driver : in out Wx_Driver; Handle : Handle_Type; Width, Height : Natural) is
      pragma Unreferenced (Driver);
   begin
      if Native_Minimum_Size (C.int (Handle), C.int (Width), C.int (Height)) = 0 then
         raise GUI_Error with "wxWidgets minimum size failed";
      end if;
   end Set_Minimum_Size;

   overriding procedure Set_Text (Driver : in out Wx_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Set_Text (C.int (Handle), S);
      C.Strings.Free (S);
      if Status = 0 then raise GUI_Error with "wxWidgets label update failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Set_Text;
   overriding function Get_Text (Driver : in out Wx_Driver; Handle : Handle_Type) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_Get_Text (C.int (Handle));
   begin
      if S = C.Strings.Null_Ptr then raise GUI_Error; end if;
      return C.Strings.Value (S);
   end Get_Text;
   overriding procedure Set_Checked (Driver : in out Wx_Driver; Handle : Handle_Type; Checked : Boolean) is
      pragma Unreferenced (Driver);
   begin
      if Native_Set_Checked (C.int (Handle), C.int (Boolean'Pos (Checked))) = 0 then raise GUI_Error; end if;
   end Set_Checked;
   overriding function Is_Checked (Driver : in out Wx_Driver; Handle : Handle_Type) return Boolean is
      pragma Unreferenced (Driver);
      Status : constant C.int := Native_Is_Checked (C.int (Handle));
   begin
      if Status < 0 then raise GUI_Error; end if;
      return Status /= 0;
   end Is_Checked;
   overriding procedure Add_Item (Driver : in out Wx_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Add_Item (C.int (Handle), S);
      C.Strings.Free (S);
      if Status = 0 then raise GUI_Error with "wxWidgets selector append failed"; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Add_Item;
   overriding procedure Clear_Items (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Clear_Items (C.int (Handle)) = 0 then raise GUI_Error; end if;
   end Clear_Items;
   overriding procedure Set_Selected (Driver : in out Wx_Driver; Handle : Handle_Type; Index : Natural) is
      pragma Unreferenced (Driver);
   begin
      if Native_Set_Selected (C.int (Handle), C.int (Index)) = 0 then
         raise GUI_Error with "Invalid selection index";
      end if;
   end Set_Selected;
   overriding function Get_Selected (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Status : constant C.int := Native_Get_Selected (C.int (Handle));
   begin
      if Status < 0 then raise GUI_Error; end if;
      return Natural (Status);
   end Get_Selected;
   overriding procedure Table_Add_Column (Driver : in out Wx_Driver; Handle : Handle_Type; Title : String; Width : Positive) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Title);
      Status := Native_Table_Column (C.int (Handle), S, C.int (Width));
      C.Strings.Free (S);
      if Status = 0 then raise GUI_Error; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Table_Add_Column;
   overriding procedure Table_Set_Column_Width (Driver : in out Wx_Driver; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Width (C.int (Handle), C.int (Column - 1), C.int (Width)) = 0 then raise GUI_Error; end if;
   end Table_Set_Column_Width;
   overriding procedure Table_Add_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array) is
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
      if Status = 0 then raise GUI_Error with "wx table append failed"; end if;
      Free_Args;
   exception
      when others => Free_Args; raise;
   end Table_Add_Row;
   overriding procedure Table_Remove_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Row : Positive) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Remove (C.int (Handle), C.int (Row - 1)) = 0 then raise GUI_Error; end if;
   end Table_Remove_Row;
   overriding procedure Table_Set_Cell (Driver : in out Wx_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String) is
      pragma Unreferenced (Driver);
      S : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      Status : C.int;
   begin
      S := C.Strings.New_String (Text);
      Status := Native_Table_Set_Cell (C.int (Handle), C.int (Row - 1), C.int (Column - 1), S);
      C.Strings.Free (S);
      if Status = 0 then raise GUI_Error; end if;
   exception
      when others =>
         if S /= C.Strings.Null_Ptr then C.Strings.Free (S); end if;
         raise;
   end Table_Set_Cell;
   overriding function Table_Get_Cell (Driver : in out Wx_Driver; Handle : Handle_Type; Row, Column : Positive) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_Table_Get_Cell (C.int (Handle), C.int (Row - 1), C.int (Column - 1));
   begin
      if S = C.Strings.Null_Ptr then raise GUI_Error; end if;
      return C.Strings.Value (S);
   end Table_Get_Cell;
   overriding procedure Table_Clear (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Clear (C.int (Handle)) = 0 then raise GUI_Error; end if;
   end Table_Clear;
   overriding procedure Table_Select_Row (Driver : in out Wx_Driver; Handle : Handle_Type; Row : Natural) is
      pragma Unreferenced (Driver);
   begin
      if Native_Table_Select (C.int (Handle), C.int (Row)) = 0 then raise GUI_Error; end if;
   end Table_Select_Row;
   overriding function Table_Selected_Row (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Index : constant C.int := Native_Table_Selected (C.int (Handle));
   begin
      if Index < 0 then raise GUI_Error; end if;
      return Natural (Index);
   end Table_Selected_Row;
   overriding function Table_Row_Count (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Count : constant C.int := Native_Table_Row_Count (C.int (Handle));
   begin
      if Count < 0 then raise GUI_Error; end if;
      return Natural (Count);
   end Table_Row_Count;
   overriding function Table_Column_Count (Driver : in out Wx_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Count : constant C.int := Native_Table_Column_Count (C.int (Handle));
   begin
      if Count < 0 then raise GUI_Error; end if;
      return Natural (Count);
   end Table_Column_Count;
   Instance : aliased Wx_Driver;
   function Driver return not null access Driver_Type'Class is (Instance'Access);
   overriding procedure Menu_Add_Separator (Driver : in out Wx_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Menu_Add_Separator (C.int (Handle)) = 0 then
         raise GUI_Error with "wxWidgets menu separator failed";
      end if;
   end Menu_Add_Separator;
   procedure Check_Modal_Failure is
   begin
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   end Check_Modal_Failure;

   function Modal_Result (Status : C.int) return Dialogs.Dialog_Result_Type is
   begin
      Check_Modal_Failure;
      case Status is
         when 0 => return Dialogs.Accepted;
         when 1 => return Dialogs.Cancelled;
         when others => raise GUI_Error with "wxWidgets dialog failed";
      end case;
   end Modal_Result;

   overriding function Message_Dialog (Driver : in out Wx_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean)
      return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver);
   begin
      return Modal_Result (Native_Message_Dialog (C.int (Parent), C.To_C (Title), C.To_C (Text),
         C.int (Dialogs.Message_Kind_Type'Pos (Kind)), C.int (Boolean'Pos (Confirm))));
   end Message_Dialog;

   overriding function File_Dialog (Driver : in out Wx_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver);
      S : constant C.Strings.chars_ptr := Native_File_Dialog (C.int (Parent), C.To_C (Title),
         C.To_C (Default_Name), C.int (File_Dialog_Mode'Pos (Mode)));
   begin
      Check_Modal_Failure;
      if S = C.Strings.Null_Ptr then raise GUI_Error with "wxWidgets file dialog failed"; end if;
      return C.Strings.Value (S);
   end File_Dialog;

   overriding procedure Dialog_Add_Button (Driver : in out Wx_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_Dialog_Add_Button (C.int (Handle), C.To_C (Text),
         C.int (Dialogs.Dialog_Result_Type'Pos (Result))) = 0 then raise GUI_Error; end if;
   end Dialog_Add_Button;

   overriding function Show_Modal (Driver : in out Wx_Driver; Handle : Handle_Type) return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver);
   begin
      return Modal_Result (Native_Show_Modal (C.int (Handle)));
   end Show_Modal;

   overriding procedure End_Modal (Driver : in out Wx_Driver; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Native_End_Modal (C.int (Handle), C.int (Dialogs.Dialog_Result_Type'Pos (Result))) = 0 then
         raise GUI_Error;
      end if;
   end End_Modal;
end NAT.Backend.Selected;
