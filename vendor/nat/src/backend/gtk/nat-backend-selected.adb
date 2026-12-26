with Interfaces.C.Strings;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Doubly_Linked_Lists;
with Ada.Task_Identification;
with Ada.Exceptions;
with Interfaces.C;
with System;
with NAT.Core.Lifetime;
with Ada.Strings.Unbounded;
with Ada.Strings.Fixed;

package body NAT.Backend.Selected is
   package C renames Interfaces.C;
   use type C.int;
   use type C.ptrdiff_t;
   use type Dialogs.Dialog_Result_Type;
   use type C.size_t;
   use type C.Strings.chars_ptr;
   use type System.Address;
   subtype Pointer is System.Address;
   Null_Pointer : constant Pointer := System.Null_Address;

   function Init (Argc, Argv : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_init_check";
   function New_Dialog return Pointer
     with Import, Convention => C, External_Name => "gtk_dialog_new";
   procedure Transient_For (Widget, Parent : Pointer)
     with Import, Convention => C, External_Name => "gtk_window_set_transient_for";
   function Dialog_Content (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_dialog_get_content_area";
   function Dialog_Button (Widget : Pointer; Text : C.char_array; Response : C.int) return Pointer
     with Import, Convention => C, External_Name => "gtk_dialog_add_button";
   procedure Dialog_Default (Widget : Pointer; Response : C.int)
     with Import, Convention => C, External_Name => "gtk_dialog_set_default_response";
   function Dialog_Run (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_dialog_run";
   procedure Dialog_Response (Widget : Pointer; Response : C.int)
     with Import, Convention => C, External_Name => "gtk_dialog_response";
   -- Construct the real GtkMessageDialog through its GObject properties,
   -- avoiding a C variadic call and preserving the Ada 2012 build mode.
   function Message_Dialog_Type return C.size_t
     with Import, Convention => C, External_Name => "gtk_message_dialog_get_type";
   function Message_Kind_Type return C.size_t
     with Import, Convention => C, External_Name => "gtk_message_type_get_type";
   function Message_Buttons_Type return C.size_t
     with Import, Convention => C, External_Name => "gtk_buttons_type_get_type";
   function Object_New (Kind : C.size_t; Count : C.unsigned; Names, Values : Pointer) return Pointer
     with Import, Convention => C, External_Name => "g_object_new_with_properties";

   function New_File_Dialog (Title : C.char_array; Parent : Pointer; Action : C.int;
      Accept_Label, Cancel_Label : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_file_chooser_native_new";
   function Native_Run (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_native_dialog_run";
   procedure Native_Hide (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_native_dialog_hide";
   procedure File_Name (Widget : Pointer; Name : C.char_array)
     with Import, Convention => C, External_Name => "gtk_file_chooser_set_current_name";
   procedure File_Overwrite (Widget : Pointer; Confirm : C.int)
     with Import, Convention => C, External_Name => "gtk_file_chooser_set_do_overwrite_confirmation";
   function File_Get (Widget : Pointer) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "gtk_file_chooser_get_filename";
   function Filename_UTF8 (Name : C.Strings.chars_ptr; Length : C.ptrdiff_t;
      Read_Count, Write_Count, Error : Pointer) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "g_filename_to_utf8";
   procedure G_Free (Value : C.Strings.chars_ptr)
     with Import, Convention => C, External_Name => "g_free";
   Response_Accept : constant C.int := -3;
   Response_OK : constant C.int := -5;
   Response_Cancel : constant C.int := -6;
   Response_Yes : constant C.int := -8;
   function New_Window (Kind : C.int) return Pointer
     with Import, Convention => C, External_Name => "gtk_window_new";
   procedure Set_Title (Widget : Pointer; Title : C.char_array)
     with Import, Convention => C, External_Name => "gtk_window_set_title";
   procedure Set_Size (Widget : Pointer; Width, Height : C.int)
     with Import, Convention => C, External_Name => "gtk_window_set_default_size";
   function New_Box (Orientation, Spacing : C.int) return Pointer
     with Import, Convention => C, External_Name => "gtk_box_new";
   function New_Grid return Pointer
     with Import, Convention => C, External_Name => "gtk_grid_new";
   procedure Grid_Attach (Grid, Child : Pointer; Left, Top, Width, Height : C.int)
     with Import, Convention => C, External_Name => "gtk_grid_attach";
   procedure Row_Spacing (Grid : Pointer; Value : C.unsigned)
     with Import, Convention => C, External_Name => "gtk_grid_set_row_spacing";
   procedure Column_Spacing (Grid : Pointer; Value : C.unsigned)
     with Import, Convention => C, External_Name => "gtk_grid_set_column_spacing";
   procedure Border (Widget : Pointer; Value : C.unsigned)
     with Import, Convention => C, External_Name => "gtk_container_set_border_width";
   function New_Button (Label : C.char_array) return Pointer
     with Import, Convention => C, External_Name => "gtk_button_new_with_label";
   function New_Label (Text : C.char_array) return Pointer
     with Import, Convention => C, External_Name => "gtk_label_new";
   procedure Label_Set (Widget : Pointer; Text : C.char_array)
     with Import, Convention => C, External_Name => "gtk_label_set_text";
   function Label_Get (Widget : Pointer) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "gtk_label_get_text";
   function New_Entry return Pointer
     with Import, Convention => C, External_Name => "gtk_entry_new";
   procedure Entry_Set (Widget : Pointer; Text : C.char_array)
     with Import, Convention => C, External_Name => "gtk_entry_set_text";
   function Entry_Get (Widget : Pointer) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "gtk_entry_get_text";
   function New_Checkbox (Text : C.char_array) return Pointer
     with Import, Convention => C, External_Name => "gtk_check_button_new_with_label";
   procedure Toggle_Set (Widget : Pointer; Active : C.int)
     with Import, Convention => C, External_Name => "gtk_toggle_button_set_active";
   function Toggle_Get (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_toggle_button_get_active";
   function New_Notebook return Pointer
     with Import, Convention => C, External_Name => "gtk_notebook_new";
   function Notebook_Append (Widget, Child, Label : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_notebook_append_page";
   function Notebook_Count (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_notebook_get_n_pages";
   function Notebook_Get (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_notebook_get_current_page";
   procedure Notebook_Set (Widget : Pointer; Index : C.int)
     with Import, Convention => C, External_Name => "gtk_notebook_set_current_page";
   function New_Selector return Pointer
     with Import, Convention => C, External_Name => "gtk_combo_box_text_new";
   procedure Combo_Append (Widget : Pointer; Text : C.char_array)
     with Import, Convention => C, External_Name => "gtk_combo_box_text_append_text";
   procedure Combo_Clear (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_combo_box_text_remove_all";
   procedure Combo_Set (Widget : Pointer; Index : C.int)
     with Import, Convention => C, External_Name => "gtk_combo_box_set_active";
   function Combo_Get (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_combo_box_get_active";
   function Combo_Model (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_combo_box_get_model";
   function Model_Count (Model, Iter : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_tree_model_iter_n_children";
   -- GTK3/GLib C ABI: GtkTreeIter and GValue are public C structures.
   type Tree_Iter is record
      Stamp : C.int := 0;
      User_Data, User_Data_2, User_Data_3 : Pointer := Null_Pointer;
   end record with Convention => C;
   type G_Value is record
      G_Type : C.size_t := 0;
      Data_1, Data_2 : C.double := 0.0;
   end record with Convention => C;
   type Type_Array is array (Positive range <>) of aliased C.size_t
     with Convention => C;
   G_Type_String : constant C.size_t := 64; -- G_TYPE_STRING
   function New_Scroll (H_Adjustment, V_Adjustment : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_scrolled_window_new";
   procedure Size_Request (Widget : Pointer; Width, Height : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_size_request";
   function New_Store (Count : C.int; Types : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_list_store_newv";
   function New_View return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_view_new";
   procedure View_Set_Model (View, Model : Pointer)
     with Import, Convention => C, External_Name => "gtk_tree_view_set_model";
   function View_Column_Count (View : Pointer) return C.unsigned
     with Import, Convention => C, External_Name => "gtk_tree_view_get_n_columns";
   function View_Model (View : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_view_get_model";
   function New_Column return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_view_column_new";
   function New_Renderer return Pointer
     with Import, Convention => C, External_Name => "gtk_cell_renderer_text_new";
   procedure Column_Pack (Column, Renderer : Pointer; Expand : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_pack_start";
   procedure Column_Attribute (Column, Renderer : Pointer; Attribute : C.char_array; Index : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_add_attribute";
   function View_Append (View, Column : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_tree_view_append_column";
   function View_Column (View : Pointer; Column : C.int) return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_view_get_column";
   procedure Column_Title (Column : Pointer; Title : C.char_array)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_set_title";
   procedure Column_Sizing (Column : Pointer; Sizing : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_set_sizing";
   procedure Column_Width (Column : Pointer; Width : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_set_fixed_width";
   procedure Column_Resizable (Column : Pointer; Resizable : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_set_resizable";
   function View_Selection (View : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_view_get_selection";
   procedure Selection_Mode (Selection : Pointer; Mode : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_selection_set_mode";
   procedure Select_Iter (Selection : Pointer; Iter : access Tree_Iter)
     with Import, Convention => C, External_Name => "gtk_tree_selection_select_iter";
   procedure Unselect_All (Selection : Pointer)
     with Import, Convention => C, External_Name => "gtk_tree_selection_unselect_all";
   function Selected_Iter (Selection, Model_Out : Pointer; Iter : access Tree_Iter) return C.int
     with Import, Convention => C, External_Name => "gtk_tree_selection_get_selected";
   function Nth_Iter (Model : Pointer; Iter : access Tree_Iter; Parent : Pointer; Index : C.int) return C.int
     with Import, Convention => C, External_Name => "gtk_tree_model_iter_nth_child";
   function Iter_Path (Model : Pointer; Iter : access Tree_Iter) return Pointer
     with Import, Convention => C, External_Name => "gtk_tree_model_get_path";
   function Path_Indices (Path : Pointer) return access C.int
     with Import, Convention => C, External_Name => "gtk_tree_path_get_indices";
   procedure Path_Free (Path : Pointer)
     with Import, Convention => C, External_Name => "gtk_tree_path_free";
   procedure Store_Append (Model : Pointer; Iter : access Tree_Iter)
     with Import, Convention => C, External_Name => "gtk_list_store_append";
   function Store_Remove (Model : Pointer; Iter : access Tree_Iter) return C.int
     with Import, Convention => C, External_Name => "gtk_list_store_remove";
   procedure Store_Clear (Model : Pointer)
     with Import, Convention => C, External_Name => "gtk_list_store_clear";
   procedure Store_Set (Model : Pointer; Iter : access Tree_Iter; Column : C.int; Value : access G_Value)
     with Import, Convention => C, External_Name => "gtk_list_store_set_value";
   function Value_Init (Value : access G_Value; Kind : C.size_t) return Pointer
     with Import, Convention => C, External_Name => "g_value_init";
   procedure Value_Enum (Value : access G_Value; Number : C.int)
     with Import, Convention => C, External_Name => "g_value_set_enum";
   procedure Value_String (Value : access G_Value; Text : C.char_array)
     with Import, Convention => C, External_Name => "g_value_set_string";
   procedure Model_Get (Model : Pointer; Iter : access Tree_Iter; Column : C.int; Value : access G_Value)
     with Import, Convention => C, External_Name => "gtk_tree_model_get_value";
   function Value_Get_String (Value : access G_Value) return C.Strings.chars_ptr
     with Import, Convention => C, External_Name => "g_value_get_string";
   procedure Value_Unset (Value : access G_Value)
     with Import, Convention => C, External_Name => "g_value_unset";

   procedure Add (Parent, Child : Pointer)
     with Import, Convention => C, External_Name => "gtk_container_add";
   procedure Pack (Parent, Child : Pointer; Expand, Fill : C.int; Padding : C.unsigned)
     with Import, Convention => C, External_Name => "gtk_box_pack_start";
   function New_Menu_Bar return Pointer
     with Import, Convention => C, External_Name => "gtk_menu_bar_new";
   function New_Menu return Pointer
     with Import, Convention => C, External_Name => "gtk_menu_new";
   function New_Menu_Item (Text : C.char_array) return Pointer
     with Import, Convention => C, External_Name => "gtk_menu_item_new_with_label";
   function New_Separator return Pointer
     with Import, Convention => C, External_Name => "gtk_separator_menu_item_new";
   procedure Set_Submenu (Item, Submenu : Pointer)
     with Import, Convention => C, External_Name => "gtk_menu_item_set_submenu";
   procedure Menu_Append (Menu, Child : Pointer)
     with Import, Convention => C, External_Name => "gtk_menu_shell_append";
   procedure Reorder (Box, Child : Pointer; Position : C.int)
     with Import, Convention => C, External_Name => "gtk_box_reorder_child";
   procedure Show_Widget (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_widget_show";
   procedure Set_Valign (Widget : Pointer; Align : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_valign";
   procedure Show_All (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_widget_show_all";
   procedure Hide (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_widget_hide";
   procedure Destroy_Widget (Widget : Pointer)
     with Import, Convention => C, External_Name => "gtk_widget_destroy";
   function Visible (Widget : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_widget_get_visible";
   procedure Main
     with Import, Convention => C, External_Name => "gtk_main";
   procedure Quit
     with Import, Convention => C, External_Name => "gtk_main_quit";
   function Connect (Widget : Pointer; Signal : C.char_array;
                     Handler, Data, Notify : Pointer; Flags : C.int) return C.unsigned_long
     with Import, Convention => C, External_Name => "g_signal_connect_data";
   function Ref_Sink (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "g_object_ref_sink";
   procedure Unref (Widget : Pointer)
     with Import, Convention => C, External_Name => "g_object_unref";
   function Idle_Add (Handler, Data : Pointer) return C.unsigned
     with Import, Convention => C, External_Name => "g_idle_add";
   function Source_Remove (Id : C.unsigned) return C.int
     with Import, Convention => C, External_Name => "g_source_remove";
   function Style_Context (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_widget_get_style_context";
   function New_Css_Provider return Pointer
     with Import, Convention => C, External_Name => "gtk_css_provider_new";
   function Load_Css (Provider : Pointer; Data : C.char_array;
      Length : C.ptrdiff_t; Error : Pointer) return C.int
     with Import, Convention => C, External_Name => "gtk_css_provider_load_from_data";
   procedure Add_Provider (Context, Provider : Pointer; Priority : C.unsigned)
     with Import, Convention => C, External_Name => "gtk_style_context_add_provider";
   procedure Remove_Provider (Context, Provider : Pointer)
     with Import, Convention => C, External_Name => "gtk_style_context_remove_provider";
   procedure Native_Minimum_Size (Widget : Pointer; Width, Height : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_size_request";
   procedure Event_Box_Visible (Widget : Pointer; Visible : C.int)
     with Import, Convention => C, External_Name => "gtk_event_box_set_visible_window";
   function New_Event_Box return Pointer
     with Import, Convention => C, External_Name => "gtk_event_box_new";
   procedure Label_Align (Widget : Pointer; Align : C.C_float)
     with Import, Convention => C, External_Name => "gtk_label_set_xalign";
   function Bin_Child (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_bin_get_child";
   procedure Set_Hexpand (Widget : Pointer; Expand : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_hexpand";
   type Style_Property is (Background, Foreground, Font_Size, Font_Weight, Native_Style);
   type Style_Providers is array (Style_Property) of Pointer;
   use type C.unsigned;
   use type C.unsigned_long;
   type Node is record
      Kind : Kind_Type;
      Widget, Box : Pointer;
      Event : Event_Id;
      Grid : Boolean := False;
      Horizontal : Boolean := False;
      Columns : Positive := 2;
      Next_Cell : Natural := 0;
      Table_Selection : Pointer := Null_Pointer;
      Activation : Event_Id := No_Event;
      Providers : Style_Providers := (others => Null_Pointer);
   end record;
   package Nodes is new Ada.Containers.Ordered_Maps (Handle_Type, Node);
   Tree : Nodes.Map;
   Last : Handle_Type := No_Handle;
   Ready, Running, Failed : Boolean := False;
   Pending : Ada.Exceptions.Exception_Occurrence;
   package Events is new Ada.Containers.Doubly_Linked_Lists (Event_Id);
   Queue : Events.List;
   use type Ada.Task_Identification.Task_Id;
   Runtime_Owner : Ada.Task_Identification.Task_Id := Ada.Task_Identification.Null_Task_Id;
   Idle : C.unsigned := 0;
   Updating_Text : Boolean := False;
   Modal_Widget, Native_Modal : Pointer := Null_Pointer;

   function Loop_Active return Boolean is
     (Running or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer);

   procedure Stop_If_Hidden is
   begin
      if not Running then return; end if;
      for N of Tree loop
         if N.Kind = Window and then Visible (N.Widget) /= 0 then return; end if;
      end loop;
      Quit;
   end Stop_If_Hidden;

   procedure Save_Failure (E : Ada.Exceptions.Exception_Occurrence) is
   begin
      if not Failed then
         Ada.Exceptions.Save_Occurrence (Pending, E);
         Failed := True;
      end if;
      if Modal_Widget /= Null_Pointer then
         Dialog_Response (Modal_Widget, Response_Cancel);
      elsif Native_Modal /= Null_Pointer then
         Native_Hide (Native_Modal);
      elsif Running then
         Quit;
      end if;
   end Save_Failure;

   function Dispatch (Data : Pointer) return C.int with Convention => C;
   function Dispatch (Data : Pointer) return C.int is
      pragma Unreferenced (Data);
      Event : Event_Id;
   begin
      Idle := 0;
      if not Loop_Active or Failed or Queue.Is_Empty then return 0; end if;
      Event := Queue.First_Element;
      Queue.Delete_First;
      NAT.Core.Lifetime.Dispatch_Click (Event);
      if Loop_Active and not Failed and not Queue.Is_Empty and Idle = 0 then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise GUI_Error with "GTK idle registration failed"; end if;
      end if;
      return 0;
   exception
      when E : others => Save_Failure (E); return 0;
   end Dispatch;

   procedure Click (Widget, Data : Pointer) with Convention => C;
   procedure Click (Widget, Data : Pointer) is
      pragma Unreferenced (Data);
   begin
      if not Loop_Active or Failed or Updating_Text then return; end if;
      for N of Tree loop
         if N.Kind = Menu_Item and then N.Widget = Widget then
            Queue.Append (N.Activation);
            exit;
         elsif ((N.Kind = Button or else N.Kind = Text_Entry or else N.Kind = Checkbox or else N.Kind = Selector or else N.Kind = Tab_Bar)
             and then N.Widget = Widget)
           or else (N.Kind = Table and then N.Table_Selection = Widget) then
            Queue.Append (N.Event);
            exit;
         end if;
      end loop;
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise GUI_Error with "GTK idle registration failed"; end if;
      end if;
   exception
      when E : others => Save_Failure (E);
   end Click;

   procedure Switch_Page (Widget, Page : Pointer; Index : C.unsigned; Data : Pointer)
     with Convention => C;
   procedure Switch_Page (Widget, Page : Pointer; Index : C.unsigned; Data : Pointer) is
      pragma Unreferenced (Page, Index);
   begin
      Click (Widget, Data);
   end Switch_Page;

   procedure Activate (View, Path, Column, Data : Pointer) with Convention => C;
   procedure Activate (View, Path, Column, Data : Pointer) is
      pragma Unreferenced (Path, Column, Data);
   begin
      if not Loop_Active or Failed or Updating_Text then return; end if;
      for N of Tree loop
         if N.Kind = Table and then N.Box = View then
            Queue.Append (N.Activation);
            exit;
         end if;
      end loop;
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise GUI_Error with "GTK idle registration failed"; end if;
      end if;
   exception
      when E : others => Save_Failure (E);
   end Activate;

   function Close (Widget, Event, Data : Pointer) return C.int with Convention => C;
   function Close (Widget, Event, Data : Pointer) return C.int is
      pragma Unreferenced (Event, Data);
   begin
      Hide (Widget);
      Stop_If_Hidden;
      return 1;
   exception
      when E : others => Save_Failure (E); return 1;
   end Close;

   -- Internal test hook: enqueue captured event identities before Run.
   function Queue_Test (Count : C.int; Activation : Boolean;
      Buttons_Only : Boolean := False) return C.int is
      W : Pointer := Null_Pointer;
      Event : Event_Id := No_Event;
   begin
      if Running or Count <= 0 then return 0; end if;
      for N of Tree loop
         if N.Kind = Button or else (not Buttons_Only and then (N.Kind in Selector | Table | Menu_Item)) then
            if W /= Null_Pointer then return 0; end if;
            W := N.Widget;
            Event := (if Activation then N.Activation else N.Event);
         end if;
      end loop;
      if W = Null_Pointer or else Event = No_Event then return 0; end if;
      -- Exercise the same deferred dispatcher used by native signals.
      for I in 1 .. Count loop
         Queue.Append (Event);
      end loop;
      if Idle = 0 then Idle := Idle_Add (Dispatch'Address, Null_Pointer); end if;
      if Idle = 0 then Queue.Clear; return 0; end if;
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
   -- Test a modal form containing other event-producing widgets.
   function Test_Queue_Button (Count : C.int) return C.int
     with Export, Convention => C, External_Name => "nat_test_queue_button";
   function Test_Queue_Button (Count : C.int) return C.int is
   begin
      return Queue_Test (Count, False, Buttons_Only => True);
   end Test_Queue_Button;

   procedure Clear_Queue is
      Status : C.int;
      pragma Unreferenced (Status);
   begin
      if Idle /= 0 then Status := Source_Remove (Idle); end if;
      Idle := 0;
      Queue.Clear;
   end Clear_Queue;

   function Build_Table (Scroll : Pointer) return Pointer is
      View : constant Pointer := New_View;
   begin
      if View = Null_Pointer then raise GUI_Error; end if;
      Add (Scroll, View);
      Selection_Mode (View_Selection (View), 1); -- GTK_SELECTION_SINGLE
      Size_Request (Scroll, 240, 150);
      return View;
   end Build_Table;

   type Gtk_Driver is new Driver_Type with null record;
   overriding function Message_Dialog (Driver : in out Gtk_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type;
   overriding function File_Dialog (Driver : in out Gtk_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String;
   overriding procedure Dialog_Add_Button (Driver : in out Gtk_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type);
   overriding function Show_Modal (Driver : in out Gtk_Driver; Handle : Handle_Type) return Dialogs.Dialog_Result_Type;
   overriding procedure End_Modal (Driver : in out Gtk_Driver; Handle : Handle_Type; Result : Dialogs.Dialog_Result_Type);
   overriding procedure Menu_Add_Separator (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding procedure Table_Add_Column (Driver : in out Gtk_Driver; Handle : Handle_Type; Title : String; Width : Positive);
   overriding procedure Table_Set_Column_Width (Driver : in out Gtk_Driver; Handle : Handle_Type; Column, Width : Positive);
   overriding procedure Table_Add_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array);
   overriding procedure Table_Remove_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Row : Positive);
   overriding procedure Table_Set_Cell (Driver : in out Gtk_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String);
   overriding function Table_Get_Cell (Driver : in out Gtk_Driver; Handle : Handle_Type; Row, Column : Positive) return String;
   overriding procedure Table_Clear (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding function Table_Row_Count (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural;
   overriding function Table_Column_Count (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Table_Select_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Row : Natural);
   overriding function Table_Selected_Row (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Add_Item (Driver : in out Gtk_Driver; Handle : Handle_Type; Text : String);
   overriding procedure Clear_Items (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding procedure Set_Selected (Driver : in out Gtk_Driver; Handle : Handle_Type; Index : Natural);
   overriding function Get_Selected (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural;
   overriding procedure Set_Checked (Driver : in out Gtk_Driver; Handle : Handle_Type; Checked : Boolean);
   overriding function Is_Checked (Driver : in out Gtk_Driver; Handle : Handle_Type) return Boolean;
   overriding procedure Set_Text (Driver : in out Gtk_Driver; Handle : Handle_Type; Text : String);
   overriding function Get_Text (Driver : in out Gtk_Driver; Handle : Handle_Type) return String;

   overriding procedure Set_Background (Driver : in out Gtk_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Foreground (Driver : in out Gtk_Driver; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Font_Size (Driver : in out Gtk_Driver; Handle : Handle_Type; Size : Positive);
   overriding procedure Set_Font_Weight (Driver : in out Gtk_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type);
   overriding procedure Set_Native_Style (Driver : in out Gtk_Driver; Handle : Handle_Type; Rule : String);
   overriding procedure Set_Left_Aligned (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding procedure Set_Minimum_Size (Driver : in out Gtk_Driver; Handle : Handle_Type; Width, Height : Natural);
   overriding procedure Set_Layout (Driver : in out Gtk_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural);
   overriding function Create (Driver : in out Gtk_Driver; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type;
   overriding procedure Destroy (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding procedure Show (Driver : in out Gtk_Driver; Handle : Handle_Type);
   overriding procedure Run (Driver : in out Gtk_Driver; Handle : Handle_Type);

   overriding function Create (Driver : in out Gtk_Driver; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type is
      pragma Unreferenced (Driver);
      W, B, Selection : Pointer := Null_Pointer;
      P : Node;
      Signal : C.unsigned_long;
      Owned : Boolean := False;
   begin
      if Last = Handle_Type'Last then raise GUI_Error with "GTK handles exhausted"; end if;
      if Kind = Application then
         if not Tree.Is_Empty then raise GUI_Error; end if;
         if Ready and then Runtime_Owner /= Ada.Task_Identification.Current_Task then
            raise GUI_Error with "GTK runtime belongs to another task";
         end if;
         if not Ready then
            if Init (Null_Pointer, Null_Pointer) = 0 then
               raise GUI_Error with "GTK initialization failed";
            end if;
            Runtime_Owner := Ada.Task_Identification.Current_Task;
            Ready := True;
         end if;
      else
         P := Tree.Element (Parent);
         case Kind is
            when Window => W := New_Window (0);
            when Dialog => W := New_Dialog;
            when Panel => W := New_Event_Box;
            when Tab => W := New_Box (1, 0);
            when Tab_Bar => W := New_Notebook;
            when Button => W := New_Button (C.To_C (Text));
            when Label => W := New_Label (C.To_C (Text));
            when Text_Entry => W := New_Entry;
            when Checkbox => W := New_Checkbox (C.To_C (Text));
            when Selector => W := New_Selector;
            when Table => W := New_Scroll (Null_Pointer, Null_Pointer);
            when Menu_Bar => W := New_Menu_Bar;
            when Menu | Menu_Item => W := New_Menu_Item (C.To_C (Text));
            when Application => null;
         end case;
         if W = Null_Pointer then raise GUI_Error with "GTK create failed"; end if;
         W := Ref_Sink (W);
         Owned := True;
         case Kind is
            when Window =>
               Set_Title (W, C.To_C (Text));
               Set_Size (W, C.int (Width), C.int (Height));
               B := New_Box (1, 0);
               if B = Null_Pointer then raise GUI_Error; end if;
               Add (W, B);
               Signal := Connect (W, C.To_C ("delete-event"), Close'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Dialog =>
               Set_Title (W, C.To_C (Text));
               Set_Size (W, C.int (Width), C.int (Height));
               Transient_For (W, P.Widget);
               B := Dialog_Content (W);
               if B = Null_Pointer then raise GUI_Error; end if;
            when Panel | Tab =>
               B := New_Box (1, 4);
               if B = Null_Pointer then raise GUI_Error; end if;
               if Kind = Panel then
                  Event_Box_Visible (W, 0);
                  Add (W, B);
               else
                  Pack (W, B, 1, 1, 0);
               end if;
               if Kind = Tab then
                  Updating_Text := True;
                  if Notebook_Append (P.Widget, W, New_Label (C.To_C (Text))) < 0 then
                     raise GUI_Error with "GTK tab creation failed";
                  end if;
                  Show_All (W);
                  Updating_Text := False;
               end if;
            when Tab_Bar =>
               Signal := Connect (W, C.To_C ("switch-page"), Switch_Page'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Button =>
               Signal := Connect (W, C.To_C ("clicked"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Text_Entry =>
               Entry_Set (W, C.To_C (Text));
               Signal := Connect (W, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Checkbox =>
               Toggle_Set (W, C.int (Width));
               Signal := Connect (W, C.To_C ("toggled"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Selector =>
               Signal := Connect (W, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Table =>
               B := Build_Table (W);
               Selection := View_Selection (B);
               Signal := Connect (Selection, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
               Signal := Connect (B, C.To_C ("row-activated"), Activate'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
            when Menu_Bar =>
               Pack (P.Box, W, 0, 0, 0);
               if Expand then Reorder (P.Box, W, 0); end if;
               Show_Widget (W);
            when Menu =>
               B := New_Menu;
               if B = Null_Pointer then raise GUI_Error; end if;
               Set_Submenu (W, B);
               Menu_Append (P.Widget, W);
               Show_All (W);
            when Menu_Item =>
               Signal := Connect (W, C.To_C ("activate"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then raise GUI_Error; end if;
               Menu_Append (P.Box, W);
               Show_All (W);
            when Label | Application => null;
         end case;
         if Kind = Panel or Kind = Button or Kind = Label or Kind = Text_Entry or Kind = Checkbox or Kind = Selector or Kind = Table or Kind = Tab_Bar then
            if Kind /= Panel and then Kind /= Table and then Kind /= Tab_Bar and then P.Horizontal then
               Set_Valign (W, 1); -- GTK_ALIGN_START
            end if;
            if P.Grid then
               if Kind = Panel and then Expand then Set_Hexpand (W, 1); end if;
               Grid_Attach (P.Box, W, C.int (P.Next_Cell mod P.Columns),
                            C.int (P.Next_Cell / P.Columns), 1, 1);
               P.Next_Cell := P.Next_Cell + 1;
               Tree.Replace (Parent, P);
            elsif Kind = Panel or Kind = Table or Kind = Tab_Bar then
               Pack (P.Box, W, C.int (Boolean'Pos (Kind /= Panel or else Expand)), 1, 0);
            else
               Pack (P.Box, W, 0, 0, 0);
            end if;
         end if;
      end if;
      Last := Last + 1;
      Tree.Insert (Last, Node'(Kind, W, B, Event, Table_Selection => Selection, Activation => Activate_Event, others => <>));
      return Last;
   exception
      when others =>
         Updating_Text := True;
         if Owned then Destroy_Widget (W); Unref (W); end if;
         Updating_Text := False;
         raise;
   end Create;

   function Style_Widget (N : Node) return Pointer is
     (if N.Kind = Table then N.Box else N.Widget);

   procedure Release_Styles (N : Node) is
   begin
      for Provider of N.Providers loop
         if Provider /= Null_Pointer then
            Remove_Provider (Style_Context (Style_Widget (N)), Provider);
            Unref (Provider);
         end if;
      end loop;
   end Release_Styles;

   overriding procedure Destroy (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind = Application then
         Clear_Queue;
      else
         Updating_Text := True;
         Release_Styles (N);
         Destroy_Widget (N.Widget);
         Unref (N.Widget);
         Updating_Text := False;
      end if;
      Tree.Delete (Handle);
      Stop_If_Hidden;
   end Destroy;

   overriding procedure Show (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Widget = Null_Pointer then raise GUI_Error; end if;
      Show_All (N.Widget);
   end Show;

   overriding procedure Run (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Has_Window : Boolean := False;
   begin
      if Tree.Element (Handle).Kind /= Application then raise GUI_Error; end if;
      for N of Tree loop
         if N.Kind = Window and then Visible (N.Widget) /= 0 then Has_Window := True; end if;
      end loop;
      if not Has_Window then return; end if;
      Failed := False;
      Running := True;
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise GUI_Error; end if;
      end if;
      Main;
      Running := False;
      Clear_Queue;
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   exception
      when others => Running := False; Clear_Queue; raise;
   end Run;

   overriding procedure Set_Layout (Driver : in out Gtk_Driver; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural) is
      pragma Unreferenced (Driver);
      N : Node := Tree.Element (Handle);
      B : Pointer;
      use type Layout.Layout_Type;
   begin
      if (N.Kind /= Panel and then N.Kind /= Tab) or Columns = 0 then raise GUI_Error; end if;
      if Mode = Layout.Grid then
         B := New_Grid;
      else
         B := New_Box (C.int (Boolean'Pos (Mode = Layout.Vertical)), C.int (Spacing));
      end if;
      if B = Null_Pointer then raise GUI_Error; end if;
      if Mode = Layout.Grid then
         Row_Spacing (B, C.unsigned (Spacing));
         Column_Spacing (B, C.unsigned (Spacing));
      end if;
      Destroy_Widget (N.Box);
      if N.Kind = Panel then
         Border (B, C.unsigned (Padding));
         Add (N.Widget, B);
      else
         Border (N.Widget, C.unsigned (Padding));
         Pack (N.Widget, B, 1, 1, 0);
      end if;
      N.Box := B;
      N.Grid := Mode = Layout.Grid;
      N.Horizontal := Mode = Layout.Horizontal;
      N.Columns := Columns;
      N.Next_Cell := 0;
      Tree.Replace (Handle, N);
   end Set_Layout;
   -- Each property has a separate local provider. Replacing one property
   -- leaves the other properties and all other widgets untouched.
   procedure Apply_Style (Handle : Handle_Type; Property : Style_Property; Rule : String) is
      N : Node := Tree.Element (Handle);
      Context : constant Pointer := Style_Context (Style_Widget (N));
      Previous : constant Pointer := N.Providers (Property);
      Provider : Pointer := New_Css_Provider;
      Attached : Boolean := False;
      Was_Updating : constant Boolean := Updating_Text;
      -- A table's normal colors must not mask its selected-row state.
      Selector : constant String :=
        (if N.Kind = Table and then Property in Background | Foreground
         then "*:not(:selected)" else "*");
      CSS : constant String :=
        (if Property = Native_Style and then Ada.Strings.Fixed.Index (Rule, "{") /= 0
         then Rule else Selector & " { " & Rule & " }");
   begin
      if Provider = Null_Pointer then raise GUI_Error with "GTK CSS provider failed"; end if;
      if Load_Css (Provider, C.To_C (CSS), -1, Null_Pointer) = 0 then
         raise GUI_Error with "GTK style failed";
      end if;
      Updating_Text := True;
      Add_Provider (Context, Provider, 600); -- GTK_STYLE_PROVIDER_PRIORITY_APPLICATION
      Attached := True;
      N.Providers (Property) := Provider;
      Tree.Replace (Handle, N);
      -- The registry now owns the provider reference.
      Provider := Null_Pointer;
      if Previous /= Null_Pointer then
         Remove_Provider (Context, Previous);
         Unref (Previous);
      end if;
      Updating_Text := Was_Updating;
   exception
      when others =>
         if Provider /= Null_Pointer then
            if Attached then Remove_Provider (Context, Provider); end if;
            Unref (Provider);
         end if;
         Updating_Text := Was_Updating;
         raise;
   end Apply_Style;

   function CSS_Color (Color : Styles.Color_Type) return String is
     ("rgb(" & Styles.Color_Component'Image (Color.Red) & "," &
      Styles.Color_Component'Image (Color.Green) & "," &
      Styles.Color_Component'Image (Color.Blue) & ")");

   overriding procedure Set_Background (Driver : in out Gtk_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
   begin
      if Tree.Element (Handle).Kind = Panel then
         Event_Box_Visible (Tree.Element (Handle).Widget, 1);
      end if;
      Apply_Style (Handle, Background, "background-color: " & CSS_Color (Color) & "; background-image: none;");
   end Set_Background;
   overriding procedure Set_Foreground (Driver : in out Gtk_Driver; Handle : Handle_Type; Color : Styles.Color_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Foreground, "color: " & CSS_Color (Color) & ";");
   end Set_Foreground;
   overriding procedure Set_Font_Size (Driver : in out Gtk_Driver; Handle : Handle_Type; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Font_Size, "font-size:" & Positive'Image (Size) & "pt;");
   end Set_Font_Size;
   overriding procedure Set_Font_Weight (Driver : in out Gtk_Driver; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is
      pragma Unreferenced (Driver);
      use type Styles.Font_Weight_Type;
   begin
      Apply_Style (Handle, Font_Weight, (if Weight = Styles.Bold then "font-weight: bold;" else "font-weight: normal;"));
   end Set_Font_Weight;

   overriding procedure Set_Native_Style (Driver : in out Gtk_Driver; Handle : Handle_Type; Rule : String) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Native_Style, Rule);
   end Set_Native_Style;

   overriding procedure Set_Left_Aligned (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
      W : constant Pointer := (if N.Kind = Button then Bin_Child (N.Widget) else N.Widget);
   begin
      if W /= Null_Pointer then Label_Align (W, 0.0); end if;
   end Set_Left_Aligned;

   overriding procedure Set_Minimum_Size (Driver : in out Gtk_Driver; Handle : Handle_Type; Width, Height : Natural) is
      pragma Unreferenced (Driver);
   begin
      Native_Minimum_Size (Tree.Element (Handle).Widget,
        (if Width = 0 then -1 else C.int (Width)),
        (if Height = 0 then -1 else C.int (Height)));
   end Set_Minimum_Size;

   overriding procedure Set_Text (Driver : in out Gtk_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      case N.Kind is
         when Label => Label_Set (N.Widget, C.To_C (Text));
         when Text_Entry =>
            Updating_Text := True;
            begin
               Entry_Set (N.Widget, C.To_C (Text));
            exception
               when others => Updating_Text := False; raise;
            end;
            Updating_Text := False;
         when others => raise GUI_Error;
      end case;
   end Set_Text;
   overriding function Get_Text (Driver : in out Gtk_Driver; Handle : Handle_Type) return String is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      case N.Kind is
         when Label => return C.Strings.Value (Label_Get (N.Widget));
         when Text_Entry => return C.Strings.Value (Entry_Get (N.Widget));
         when others => raise GUI_Error;
      end case;
   end Get_Text;
   overriding procedure Set_Checked (Driver : in out Gtk_Driver; Handle : Handle_Type; Checked : Boolean) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Checkbox then raise GUI_Error; end if;
      Updating_Text := True;
      begin
         Toggle_Set (N.Widget, C.int (Boolean'Pos (Checked)));
      exception
         when others => Updating_Text := False; raise;
      end;
      Updating_Text := False;
   end Set_Checked;
   overriding function Is_Checked (Driver : in out Gtk_Driver; Handle : Handle_Type) return Boolean is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Checkbox then raise GUI_Error; end if;
      return Toggle_Get (N.Widget) /= 0;
   end Is_Checked;
   function Selector_Widget (Handle : Handle_Type) return Pointer is
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Selector then raise GUI_Error; end if;
      return N.Widget;
   end Selector_Widget;
   overriding procedure Add_Item (Driver : in out Gtk_Driver; Handle : Handle_Type; Text : String) is
      pragma Unreferenced (Driver);
      W : constant Pointer := Selector_Widget (Handle);
      Previous : constant C.int := Combo_Get (W);
   begin
      Updating_Text := True;
      begin
         Combo_Append (W, C.To_C (Text));
         if Combo_Get (W) /= Previous then Combo_Set (W, Previous); end if;
      exception
         when others => Updating_Text := False; raise;
      end;
      Updating_Text := False;
   end Add_Item;
   overriding procedure Clear_Items (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      W : constant Pointer := Selector_Widget (Handle);
   begin
      Updating_Text := True;
      begin
         Combo_Clear (W);
      exception
         when others => Updating_Text := False; raise;
      end;
      Updating_Text := False;
   end Clear_Items;
   overriding procedure Set_Selected (Driver : in out Gtk_Driver; Handle : Handle_Type; Index : Natural) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
      W : constant Pointer := N.Widget;
      Count : C.int;
   begin
      if N.Kind = Tab_Bar then
         Count := Notebook_Count (W);
         if Index = 0 then raise GUI_Error with "Invalid tab index"; end if;
      elsif N.Kind = Selector then
         Count := Model_Count (Combo_Model (W), Null_Pointer);
      else
         raise GUI_Error;
      end if;
      if Index > Natural (Count) then raise GUI_Error with "Invalid selection index"; end if;
      Updating_Text := True;
      begin
         if N.Kind = Tab_Bar then
            Notebook_Set (W, C.int (Index) - 1);
         else
            Combo_Set (W, C.int (Index) - 1);
         end if;
      exception
         when others => Updating_Text := False; raise;
      end;
      Updating_Text := False;
   end Set_Selected;
   overriding function Get_Selected (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      if Tree.Element (Handle).Kind = Tab_Bar then
         return Natural (Notebook_Get (Tree.Element (Handle).Widget) + 1);
      end if;
      return Natural (Combo_Get (Selector_Widget (Handle)) + 1);
   end Get_Selected;
   function Table_Node (Handle : Handle_Type) return Node is
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Table then raise GUI_Error; end if;
      return N;
   end Table_Node;
   -- GtkListStore owns the rows. A new empty store is needed when its
   -- column schema changes; Add_Column is only allowed on empty tables.
   overriding procedure Table_Add_Column (Driver : in out Gtk_Driver; Handle : Handle_Type; Title : String; Width : Positive) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Count : constant Positive := Natural (View_Column_Count (N.Box)) + 1;
      Types : Type_Array (1 .. Count) := (others => G_Type_String);
      Store, Col, Renderer : Pointer := Null_Pointer;
      Status : C.int;
   begin
      Store := New_Store (C.int (Count), Types (1)'Address);
      if Store = Null_Pointer then raise GUI_Error; end if;
      Col := New_Column;
      if Col = Null_Pointer then raise GUI_Error; end if;
      Col := Ref_Sink (Col);
      Renderer := New_Renderer;
      if Renderer = Null_Pointer then raise GUI_Error; end if;
      Column_Pack (Col, Renderer, 1);
      Column_Attribute (Col, Renderer, C.To_C ("text"), C.int (Count - 1));
      Column_Title (Col, C.To_C (Title));
      Column_Sizing (Col, 2); -- GTK_TREE_VIEW_COLUMN_FIXED
      Column_Width (Col, C.int (Width));
      Column_Resizable (Col, 1);
      Updating_Text := True;
      Status := View_Append (N.Box, Col);
      if Status <= 0 then raise GUI_Error; end if;
      View_Set_Model (N.Box, Store);
      Updating_Text := False;
      Unref (Col);
      Unref (Store);
   exception
      when others =>
         Updating_Text := False;
         if Col /= Null_Pointer then Unref (Col); end if;
         if Store /= Null_Pointer then Unref (Store); end if;
         raise;
   end Table_Add_Column;
   overriding procedure Table_Set_Column_Width (Driver : in out Gtk_Driver; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Col : constant Pointer := View_Column (N.Box, C.int (Column - 1));
   begin
      if Col = Null_Pointer then raise GUI_Error; end if;
      Column_Width (Col, C.int (Width));
   end Table_Set_Column_Width;
   procedure Put_Cell (Model : Pointer; Iter : access Tree_Iter; Column : C.int; Text : String) is
      Value : aliased G_Value;
   begin
      if Value_Init (Value'Access, G_Type_String) = Null_Pointer then raise GUI_Error; end if;
      begin
         Value_String (Value'Access, C.To_C (Text));
         Store_Set (Model, Iter, Column, Value'Access);
      exception
         when others => Value_Unset (Value'Access); raise;
      end;
      Value_Unset (Value'Access);
   end Put_Cell;
   overriding procedure Table_Add_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Cells : Tables.Cell_Array) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Model : constant Pointer := View_Model (N.Box);
      Iter : aliased Tree_Iter;
      Added : Boolean := False;
      Status : C.int;
      pragma Unreferenced (Status);
      use Ada.Strings.Unbounded;
   begin
      Updating_Text := True;
      begin
         Store_Append (Model, Iter'Access);
         Added := True;
         for I in Cells'Range loop
            Put_Cell (Model, Iter'Access, C.int (I - Cells'First), To_String (Cells (I)));
         end loop;
      exception
         when others =>
            if Added then Status := Store_Remove (Model, Iter'Access); end if;
            Updating_Text := False;
            raise;
      end;
      Updating_Text := False;
   end Table_Add_Row;
   procedure Find_Row (Model : Pointer; Row : Positive; Iter : access Tree_Iter) is
   begin
      if Model = Null_Pointer or else Nth_Iter (Model, Iter, Null_Pointer, C.int (Row - 1)) = 0 then
         raise GUI_Error with "GTK table row missing";
      end if;
   end Find_Row;
   overriding procedure Table_Remove_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Row : Positive) is
      N : constant Node := Table_Node (Handle);
      Model : constant Pointer := View_Model (N.Box);
      Iter : aliased Tree_Iter;
      Status : C.int;
      pragma Unreferenced (Status);
   begin
      Find_Row (Model, Row, Iter'Access);
      Updating_Text := True;
      if Table_Selected_Row (Driver, Handle) = Row then
         Unselect_All (N.Table_Selection);
      end if;
      Status := Store_Remove (Model, Iter'Access);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Table_Remove_Row;
   overriding procedure Table_Set_Cell (Driver : in out Gtk_Driver; Handle : Handle_Type; Row, Column : Positive; Text : String) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Model : constant Pointer := View_Model (N.Box);
      Iter : aliased Tree_Iter;
   begin
      Find_Row (Model, Row, Iter'Access);
      Updating_Text := True;
      Put_Cell (Model, Iter'Access, C.int (Column - 1), Text);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Table_Set_Cell;
   overriding function Table_Get_Cell (Driver : in out Gtk_Driver; Handle : Handle_Type; Row, Column : Positive) return String is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
      Iter : aliased Tree_Iter;
      Value : aliased G_Value;
      S : C.Strings.chars_ptr;
   begin
      Find_Row (Model, Row, Iter'Access);
      Model_Get (Model, Iter'Access, C.int (Column - 1), Value'Access);
      begin
         S := Value_Get_String (Value'Access);
         declare
            Result : constant String := (if S = C.Strings.Null_Ptr then "" else C.Strings.Value (S));
         begin
            Value_Unset (Value'Access);
            return Result;
         end;
      exception
         when others =>
            if Value.G_Type /= 0 then Value_Unset (Value'Access); end if;
            raise;
      end;
   end Table_Get_Cell;
   overriding procedure Table_Clear (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
   begin
      if Model = Null_Pointer then return; end if;
      Updating_Text := True;
      Store_Clear (Model);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Table_Clear;
   overriding procedure Table_Select_Row (Driver : in out Gtk_Driver; Handle : Handle_Type; Row : Natural) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Iter : aliased Tree_Iter;
   begin
      if View_Model (N.Box) = Null_Pointer then return; end if;
      if Row /= 0 then Find_Row (View_Model (N.Box), Row, Iter'Access); end if;
      Updating_Text := True;
      if Row = 0 then Unselect_All (N.Table_Selection);
      else Select_Iter (N.Table_Selection, Iter'Access); end if;
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Table_Select_Row;
   overriding function Table_Selected_Row (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Iter : aliased Tree_Iter;
      Path : Pointer := Null_Pointer;
      Index : Natural;
   begin
      if View_Model (N.Box) = Null_Pointer or else
         Selected_Iter (N.Table_Selection, Null_Pointer, Iter'Access) = 0 then return 0; end if;
      Path := Iter_Path (View_Model (N.Box), Iter'Access);
      if Path = Null_Pointer then raise GUI_Error; end if;
      Index := Natural (Path_Indices (Path).all) + 1;
      Path_Free (Path);
      Path := Null_Pointer;
      return Index;
   exception
      when others =>
         if Path /= Null_Pointer then Path_Free (Path); end if;
         raise;
   end Table_Selected_Row;
   overriding function Table_Row_Count (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
   begin
      if Model = Null_Pointer then return 0; end if;
      return Natural (Model_Count (Model, Null_Pointer));
   end Table_Row_Count;
   overriding function Table_Column_Count (Driver : in out Gtk_Driver; Handle : Handle_Type) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Natural (View_Column_Count (Table_Node (Handle).Box));
   end Table_Column_Count;
   Instance : aliased Gtk_Driver;
   function Driver return not null access Driver_Type'Class is (Instance'Access);
   overriding procedure Menu_Add_Separator (Driver : in out Gtk_Driver; Handle : Handle_Type) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
      W : Pointer;
   begin
      if N.Kind /= Menu then raise GUI_Error; end if;
      W := New_Separator;
      if W = Null_Pointer then raise GUI_Error; end if;
      Menu_Append (N.Box, W);
      Show_Widget (W);
   end Menu_Add_Separator;
   procedure Schedule_Pending is
   begin
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise GUI_Error with "GTK idle registration failed"; end if;
      end if;
   end Schedule_Pending;

   procedure Discard_Modal_Events is
      Curs : Events.Cursor := Queue.First;
      Next_Curs : Events.Cursor;
   begin
      while Events.Has_Element (Curs) loop
         Next_Curs := Events.Next (Curs);
         if NAT.Core.Lifetime.Event_In_Active_Dialog (Events.Element (Curs)) then
            Queue.Delete (Curs);
         end if;
         Curs := Next_Curs;
      end loop;
   end Discard_Modal_Events;

   procedure Check_Modal_Failure is
   begin
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   end Check_Modal_Failure;

   function Run_Widget_Modal (W : Pointer) return C.int is
      R : C.int;
   begin
      Modal_Widget := W;
      Schedule_Pending;
      Show_All (W);
      R := Dialog_Run (W);
      Hide (W);
      Discard_Modal_Events;
      Modal_Widget := Null_Pointer;
      Check_Modal_Failure;
      return R;
   exception
      when others =>
         Hide (W);
         Discard_Modal_Events;
         Modal_Widget := Null_Pointer;
         raise;
   end Run_Widget_Modal;

   function New_Message (Kind, Buttons : C.int; Text : String) return Pointer is
      type Name_Array is array (Positive range <>) of aliased C.Strings.chars_ptr with Convention => C;
      type Property_Array is array (Positive range <>) of aliased G_Value with Convention => C;
      Names : Name_Array (1 .. 3) := (others => C.Strings.Null_Ptr);
      Values : Property_Array (1 .. 3) := (others => (others => <>));
      W, Ignored : Pointer;
      pragma Unreferenced (Ignored);

      procedure Cleanup is
      begin
         -- A zero-initialized GValue has no type until g_value_init succeeds.
         for I in Values'Range loop
            if Values (I).G_Type /= 0 then Value_Unset (Values (I)'Access); end if;
         end loop;
         for I in Names'Range loop
            if Names (I) /= C.Strings.Null_Ptr then C.Strings.Free (Names (I)); end if;
         end loop;
      end Cleanup;
   begin
      Names (1) := C.Strings.New_String ("message-type");
      Names (2) := C.Strings.New_String ("buttons");
      Names (3) := C.Strings.New_String ("text");
      Ignored := Value_Init (Values (1)'Access, Message_Kind_Type);
      Value_Enum (Values (1)'Access, Kind);
      Ignored := Value_Init (Values (2)'Access, Message_Buttons_Type);
      Value_Enum (Values (2)'Access, Buttons);
      Ignored := Value_Init (Values (3)'Access, G_Type_String);
      Value_String (Values (3)'Access, C.To_C (Text));
      W := Object_New (Message_Dialog_Type, 3, Names (1)'Address, Values (1)'Address);
      Cleanup;
      return W;
   exception
      when others => Cleanup; raise;
   end New_Message;

   overriding function Message_Dialog (Driver : in out Gtk_Driver; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean)
      return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver);
      W : Pointer := Null_Pointer;
      R : C.int;
      K : C.int;
   begin
      case Kind is
         when Dialogs.Information => K := 0;
         when Dialogs.Warning => K := 1;
         when Dialogs.Error => K := 3;
      end case;
      -- GTK_MESSAGE_QUESTION=2; GTK_BUTTONS_OK=1, YES_NO=4.
      W := New_Message ((if Confirm then 2 else K), (if Confirm then 4 else 1), Text);
      if W = Null_Pointer then raise GUI_Error; end if;
      W := Ref_Sink (W);
      Transient_For (W, Tree.Element (Parent).Widget);
      Set_Title (W, C.To_C (Title));
      Dialog_Default (W, (if Confirm then -9 else Response_OK));
      R := Run_Widget_Modal (W);
      Destroy_Widget (W);
      Unref (W);
      W := Null_Pointer;
      return (if R = Response_OK or else R = Response_Yes then Dialogs.Accepted else Dialogs.Cancelled);
   exception
      when others =>
         if W /= Null_Pointer then Destroy_Widget (W); Unref (W); end if;
         raise;
   end Message_Dialog;

   overriding function File_Dialog (Driver : in out Gtk_Driver; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver);
      W : Pointer := Null_Pointer;
      Path, UTF8 : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      R : C.int;
      Value : Ada.Strings.Unbounded.Unbounded_String;
   begin
      W := New_File_Dialog (C.To_C (Title), Tree.Element (Parent).Widget,
                            C.int (File_Dialog_Mode'Pos (Mode)), Null_Pointer, Null_Pointer);
      if W = Null_Pointer then raise GUI_Error; end if;
      if Mode = Save_File then
         File_Overwrite (W, 1);
         if Default_Name'Length > 0 then File_Name (W, C.To_C (Default_Name)); end if;
      end if;
      Native_Modal := W;
      Schedule_Pending;
      R := Native_Run (W);
      Native_Modal := Null_Pointer;
      Check_Modal_Failure;
      if R = Response_Accept then
         Path := File_Get (W);
         if Path = C.Strings.Null_Ptr then raise GUI_Error with "Missing selected filename"; end if;
         UTF8 := Filename_UTF8 (Path, -1, Null_Pointer, Null_Pointer, Null_Pointer);
         if UTF8 = C.Strings.Null_Ptr then raise GUI_Error with "Filename is not convertible to UTF-8"; end if;
         Value := Ada.Strings.Unbounded.To_Unbounded_String (C.Strings.Value (UTF8));
         G_Free (UTF8);
         UTF8 := C.Strings.Null_Ptr;
         G_Free (Path);
         Path := C.Strings.Null_Ptr;
      end if;
      Unref (W);
      W := Null_Pointer;
      return Ada.Strings.Unbounded.To_String (Value);
   exception
      when others =>
         Native_Modal := Null_Pointer;
         if UTF8 /= C.Strings.Null_Ptr then G_Free (UTF8); end if;
         if Path /= C.Strings.Null_Ptr then G_Free (Path); end if;
         if W /= Null_Pointer then Native_Hide (W); Unref (W); end if;
         raise;
   end File_Dialog;

   function To_Response (Result : Dialogs.Dialog_Result_Type) return C.int is
     (if Result = Dialogs.Accepted then Response_OK else Response_Cancel);

   overriding procedure Dialog_Add_Button (Driver : in out Gtk_Driver; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver);
      W : constant Pointer := Tree.Element (Handle).Widget;
      Button_Widget : constant Pointer := Dialog_Button (W, C.To_C (Text), To_Response (Result));
   begin
      if Button_Widget = Null_Pointer then raise GUI_Error; end if;
      if Result = Dialogs.Accepted then Dialog_Default (W, Response_OK); end if;
   end Dialog_Add_Button;

   overriding function Show_Modal (Driver : in out Gtk_Driver; Handle : Handle_Type)
      return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Driver);
      R : constant C.int := Run_Widget_Modal (Tree.Element (Handle).Widget);
   begin
      return (if R = Response_OK then Dialogs.Accepted else Dialogs.Cancelled);
   end Show_Modal;

   overriding procedure End_Modal (Driver : in out Gtk_Driver; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      Dialog_Response (Tree.Element (Handle).Widget, To_Response (Result));
   end End_Modal;
end NAT.Backend.Selected;
