with Interfaces.C.Strings;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Containers.Doubly_Linked_Lists;
with Ada.Task_Identification;
with Ada.Exceptions;
with Interfaces.C;
with System;
with Ada.Strings.Unbounded;

package body NAT.GUI.Backend.GTK is
   -- Native identities are private to this adapter.
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;

   -- Implementation-local widget classification.
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);

   Emit_Event : Event_Handler := null;
   Modal_Event : Event_Query := null;
   package C renames Interfaces.C;
   use type C.int;
   use type C.ptrdiff_t;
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
   function Native_Message_Kind_Type return C.size_t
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
   function New_Event_Box return Pointer
     with Import, Convention => C, External_Name => "gtk_event_box_new";
   procedure Event_Box_Visible (Widget : Pointer; Visible : C.int)
     with Import, Convention => C, External_Name => "gtk_event_box_set_visible_window";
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
   function PNG_Loader (Image_Type : C.char_array; Error : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gdk_pixbuf_loader_new_with_type";
   function Loader_Write (Loader, Data : Pointer; Size : C.size_t; Error : Pointer) return C.int
     with Import, Convention => C, External_Name => "gdk_pixbuf_loader_write";
   function Loader_Close (Loader, Error : Pointer) return C.int
     with Import, Convention => C, External_Name => "gdk_pixbuf_loader_close";
   function Loader_Pixbuf (Loader : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gdk_pixbuf_loader_get_pixbuf";
   function New_Image (Pixbuf : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_image_new_from_pixbuf";
   procedure Button_Image (Widget, Picture : Pointer)
     with Import, Convention => C, External_Name => "gtk_button_set_image";
   procedure Button_Always_Show_Image (Widget : Pointer; Enabled : C.int)
     with Import, Convention => C, External_Name => "gtk_button_set_always_show_image";
   procedure Button_Image_Position (Widget : Pointer; Position : C.int)
     with Import, Convention => C, External_Name => "gtk_button_set_image_position";
   function New_Label (Text : C.char_array) return Pointer
     with Import, Convention => C, External_Name => "gtk_label_new";
   procedure Label_Alignment (Widget : Pointer; Alignment : C.C_float)
     with Import, Convention => C, External_Name => "gtk_label_set_xalign";
   procedure Button_Alignment (Widget : Pointer; X, Y : C.C_float)
     with Import, Convention => C, External_Name => "gtk_button_set_alignment";
   function Children (Widget : Pointer) return Pointer
     with Import, Convention => C, External_Name => "gtk_container_get_children";
   procedure Free_List (List : Pointer)
     with Import, Convention => C, External_Name => "g_list_free";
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
   procedure Column_Clickable (Column : Pointer; Clickable : C.int)
     with Import, Convention => C, External_Name => "gtk_tree_view_column_set_clickable";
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
   procedure Set_Halign (Widget : Pointer; Align : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_halign";
   procedure Set_Hexpand (Widget : Pointer; Expand : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_hexpand";
   procedure Set_Vexpand (Widget : Pointer; Expand : C.int)
     with Import, Convention => C, External_Name => "gtk_widget_set_vexpand";
   procedure Set_Child_Packing (Box, Child : Pointer; Expand, Fill : C.int;
                                Padding : C.unsigned; Pack_Type : C.int)
     with Import, Convention => C, External_Name => "gtk_box_set_child_packing";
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
   type Style_Property is (Background, Foreground, Font_Size, Font_Weight);
   type Style_Providers is array (Style_Property) of Pointer;
   use type C.unsigned;
   use type C.unsigned_long;
   package Column_Events is new Ada.Containers.Vectors (Positive, Event_Id);
   type Node is record
      Kind : Kind_Type;
      Widget, Box : Pointer;
      Event : Event_Id;
      Layout_Host : Pointer := Null_Pointer;
      Parent : Handle_Type := No_Handle;
      Grid : Boolean := False;
      Horizontal : Boolean := False;
      Columns : Positive := 2;
      Next_Cell : Natural := 0;
      Table_Selection : Pointer := Null_Pointer;
      Activation : Event_Id := No_Event;
      Providers : Style_Providers := (others => Null_Pointer);
      Headers : Column_Events.Vector;
   end record;
   package Nodes is new Ada.Containers.Ordered_Maps (Handle_Type, Node);
   Tree : Nodes.Map;
   Last : Handle_Type := No_Handle;
   Ready, Running, Failed, Stop_Requested : Boolean := False;
   Pending : Ada.Exceptions.Exception_Occurrence;
   package Events is new Ada.Containers.Doubly_Linked_Lists (Event_Id);
   Queue : Events.List;
   use type Ada.Task_Identification.Task_Id;
   Runtime_Owner : Ada.Task_Identification.Task_Id := Ada.Task_Identification.Null_Task_Id;
   Idle : C.unsigned := 0;
   Updating_Text : Boolean := False;
   Modal_Widget, Native_Modal : Pointer := Null_Pointer;
   Modal_Closing : Boolean := False;

   function Loop_Active return Boolean is
     (Running or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer);

   procedure Stop_If_Hidden is
   begin
      if not Running or else Stop_Requested then return; end if;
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
      if not Loop_Active or Failed or Stop_Requested or Queue.Is_Empty then return 0; end if;
      Event := Queue.First_Element;
      Queue.Delete_First;
      if Emit_Event /= null then Emit_Event.all (Event); end if;
      if Running and then Stop_Requested and then
        Modal_Widget = Null_Pointer and then Native_Modal = Null_Pointer then
         Quit;
      elsif Loop_Active and not Failed and not Stop_Requested and not Queue.Is_Empty and Idle = 0 then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise Backend_Error with "GTK idle registration failed"; end if;
      end if;
      return 0;
   exception
      when E : others => Save_Failure (E); return 0;
   end Dispatch;

   procedure Click (Widget, Data : Pointer) with Convention => C;
   procedure Click (Widget, Data : Pointer) is
      pragma Unreferenced (Data);
   begin
      if not Loop_Active or Failed or Stop_Requested or Updating_Text then return; end if;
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
         if Idle = 0 then raise Backend_Error with "GTK idle registration failed"; end if;
      end if;
   exception
      when E : others => Save_Failure (E);
   end Click;

   procedure Header_Click (Widget, Data : Pointer) with Convention => C;
   procedure Header_Click (Widget, Data : Pointer) is
      pragma Unreferenced (Data);
   begin
      if not Loop_Active or Failed or Stop_Requested or Updating_Text then return; end if;
      for N of Tree loop
         if N.Kind = Table then
            for I in N.Headers.First_Index .. N.Headers.Last_Index loop
               if N.Headers.Element (I) /= No_Event and then View_Column (N.Box, C.int (I - 1)) = Widget then
                  Queue.Append (N.Headers.Element (I));
                  if Idle = 0 then
                     Idle := Idle_Add (Dispatch'Address, Null_Pointer);
                     if Idle = 0 then raise Backend_Error with "GTK idle registration failed"; end if;
                  end if;
                  return;
               end if;
            end loop;
         end if;
      end loop;
   exception
      when E : others => Save_Failure (E);
   end Header_Click;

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
      if not Loop_Active or Failed or Stop_Requested or Updating_Text then return; end if;
      for N of Tree loop
         if N.Kind = Table and then N.Box = View then
            Queue.Append (N.Activation);
            exit;
         end if;
      end loop;
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise Backend_Error with "GTK idle registration failed"; end if;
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
      if View = Null_Pointer then raise Backend_Error with "GTK: Build_Table failed"; end if;
      Add (Scroll, View);
      Selection_Mode (View_Selection (View), 1); -- GTK_SELECTION_SINGLE
      Size_Request (Scroll, 240, 150);
      return View;
   end Build_Table;

   type Native_State is null record;
   procedure Local_Driver_Set_Event_Callbacks
     (Driver : in out Native_State;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is
      pragma Unreferenced (Driver);
   begin
      Emit_Event := Emit;
      Modal_Event := Belongs_To_Active_Dialog;
   end Local_Driver_Set_Event_Callbacks;

   function Create_Widget (Driver : in out Native_State; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural;
      Event, Activate_Event : Event_Id; Checked : Boolean := False; Expand : Boolean := True) return Object_Handle is
      pragma Unreferenced (Driver);
      W, B, Host, Selection : Pointer := Null_Pointer;
      P : Node;
      Signal : C.unsigned_long;
      Owned : Boolean := False;
   begin
      if Last = Handle_Type'Last then raise Backend_Error with "GTK handles exhausted"; end if;
      if Kind = Application then
         if not Tree.Is_Empty then
            raise Backend_Error with "GTK: Application_Create requires an empty widget registry";
         end if;
         if Ready and then Runtime_Owner /= Ada.Task_Identification.Current_Task then
            raise Backend_Error with "GTK runtime belongs to another task";
         end if;
         if not Ready then
            if Init (Null_Pointer, Null_Pointer) = 0 then
               raise Backend_Error with "GTK initialization failed";
            end if;
            Runtime_Owner := Ada.Task_Identification.Current_Task;
            Ready := True;
         end if;
      else
         P := Tree.Element (Parent);
         if Kind = Menu_Bar then
            for N of Tree loop
               if N.Kind = Menu_Bar and then N.Parent = Parent then
                  raise Backend_Error with "Window already has a menu bar";
               end if;
            end loop;
         end if;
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
         if W = Null_Pointer then raise Backend_Error with "GTK create failed"; end if;
         W := Ref_Sink (W);
         Owned := True;
         case Kind is
            when Window =>
               Set_Title (W, C.To_C (Text));
               Set_Size (W, C.int (Width), C.int (Height));
               Host := New_Box (1, 0);
               if Host = Null_Pointer then
                  raise Backend_Error with "GTK: window content allocation failed";
               end if;
               Add (W, Host);
               B := New_Box (1, 4);
               if B = Null_Pointer then
                  raise Backend_Error with "GTK: window layout allocation failed";
               end if;
               Pack (Host, B, 1, 1, 0);
               Signal := Connect (W, C.To_C ("delete-event"), Close'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Dialog =>
               Set_Title (W, C.To_C (Text));
               Set_Size (W, C.int (Width), C.int (Height));
               Transient_For (W, P.Widget);
               Host := Dialog_Content (W);
               if Host = Null_Pointer then
                  raise Backend_Error with "GTK: dialog content unavailable";
               end if;
               B := New_Box (1, 4);
               if B = Null_Pointer then
                  raise Backend_Error with "GTK: dialog layout allocation failed";
               end if;
               Pack (Host, B, 1, 1, 0);
            when Panel | Tab =>
               if Kind = Panel then
                  -- A GtkBox alone has no native drawing window for its background.
                  Event_Box_Visible (W, 0);
                  Host := New_Box (1, 0);
                  if Host = Null_Pointer then
                     raise Backend_Error with "GTK: panel content allocation failed";
                  end if;
                  Add (W, Host);
               else
                  Host := W;
               end if;
               B := New_Box (1, 4);
               if B = Null_Pointer then
                  raise Backend_Error with "GTK: Create_Widget content allocation failed for " & Kind_Type'Image (Kind);
               end if;
               Pack (Host, B, 1, 1, 0);
               if Kind = Tab then
                  Updating_Text := True;
                  if Notebook_Append (P.Widget, W, New_Label (C.To_C (Text))) < 0 then
                     raise Backend_Error with "GTK tab creation failed";
                  end if;
                  Show_All (W);
                  Updating_Text := False;
               end if;
            when Tab_Bar =>
               Signal := Connect (W, C.To_C ("switch-page"), Switch_Page'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Button =>
               Signal := Connect (W, C.To_C ("clicked"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Text_Entry =>
               Entry_Set (W, C.To_C (Text));
               Signal := Connect (W, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Checkbox =>
               Toggle_Set (W, C.int (Boolean'Pos (Checked)));
               Signal := Connect (W, C.To_C ("toggled"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Selector =>
               Signal := Connect (W, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Table =>
               B := Build_Table (W);
               Selection := View_Selection (B);
               Signal := Connect (Selection, C.To_C ("changed"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
               Signal := Connect (B, C.To_C ("row-activated"), Activate'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
            when Menu_Bar =>
               Pack (P.Layout_Host, W, 0, 0, 0);
               Reorder (P.Layout_Host, W, 0);
               Show_Widget (W);
            when Menu =>
               B := New_Menu;
               if B = Null_Pointer then
                  raise Backend_Error with "GTK: Create_Widget content allocation failed for " & Kind_Type'Image (Kind);
               end if;
               Set_Submenu (W, B);
               Menu_Append (P.Widget, W);
               Show_All (W);
            when Menu_Item =>
               Signal := Connect (W, C.To_C ("activate"), Click'Address,
                                  Null_Pointer, Null_Pointer, 0);
               if Signal = 0 then
                  raise Backend_Error with "GTK: Create_Widget signal registration failed for " & Kind_Type'Image (Kind);
               end if;
               Menu_Append (P.Box, W);
               Show_All (W);
            when Label | Application => null;
         end case;
         if Kind = Panel or Kind = Button or Kind = Label or Kind = Text_Entry or Kind = Checkbox or Kind = Selector or Kind = Table or Kind = Tab_Bar then
            if Kind /= Panel and then Kind /= Table and then Kind /= Tab_Bar and then P.Horizontal then
               Set_Valign (W, 1); -- GTK_ALIGN_START
            end if;
            if P.Grid then
               Grid_Attach (P.Box, W, C.int (P.Next_Cell mod P.Columns),
                            C.int (P.Next_Cell / P.Columns), 1, 1);
               P.Next_Cell := P.Next_Cell + 1;
               Tree.Replace (Parent, P);
            elsif (Kind = Panel and then Expand) or Kind = Table or Kind = Tab_Bar then
               Pack (P.Box, W, 1, 1, 0);
            else
               Pack (P.Box, W, 0, 0, 0);
            end if;
         end if;
      end if;
      Last := Last + 1;
      Tree.Insert (Last, Node'(Kind, W, B, Event, Layout_Host => Host, Parent => Parent, Table_Selection => Selection, Activation => Activate_Event, others => <>));
      return Last;
   exception
      when others =>
         Updating_Text := True;
         if Owned then Destroy_Widget (W); Unref (W); end if;
         Updating_Text := False;
         raise;
   end Create_Widget;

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

   procedure Local_Object_Destroy (Driver : in out Native_State; Handle : Object_Handle) is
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
   end Local_Object_Destroy;

   procedure Local_Widget_Show (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Widget = Null_Pointer then raise Backend_Error with "GTK: Widget_Show failed"; end if;
      Show_All (N.Widget);
   end Local_Widget_Show;

   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
      Has_Window : Boolean := False;
   begin
      if Tree.Element (Handle).Kind /= Application then raise Backend_Error with "GTK: Application_Run failed"; end if;
      for N of Tree loop
         if N.Kind = Window and then Visible (N.Widget) /= 0 then Has_Window := True; end if;
      end loop;
      if not Has_Window then return; end if;
      Failed := False;
      Stop_Requested := False;
      Running := True;
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise Backend_Error with "GTK: Application_Run failed"; end if;
      end if;
      Main;
      Running := False;
      Stop_Requested := False;
      Clear_Queue;
      if Failed then
         Failed := False;
         Ada.Exceptions.Reraise_Occurrence (Pending);
      end if;
   exception
      when others =>
         Running := False;
         Stop_Requested := False;
         Clear_Queue;
         raise;
   end Local_Application_Run;

   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
   begin
      if Tree.Element (Handle).Kind /= Application then
         raise Backend_Error with "GTK: Application_Stop failed";
      end if;
      if not Running or else Stop_Requested then return; end if;
      Stop_Requested := True;
      Clear_Queue;
      -- gtk_main_quit addresses the innermost application loop. Only call
      -- it for the outer loop once any dialog has unwound; Dispatch does so.
      if Modal_Widget /= Null_Pointer then
         if not Modal_Closing then
            Dialog_Response (Modal_Widget, Response_Cancel);
            Modal_Closing := True;
         end if;
      elsif Native_Modal /= Null_Pointer then
         Native_Hide (Native_Modal);
      else
         Quit;
      end if;
   end Local_Application_Stop;

   procedure Local_Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
      Mode : Layout_Type; Padding, Spacing : Natural; Columns : Positive) is
      pragma Unreferenced (Driver);
      N : Node := Tree.Element (Handle);
      B : Pointer;
      Existing : Pointer;
   begin
      if N.Kind not in Window | Panel | Dialog | Tab then
         raise Backend_Error with "GTK: invalid layout container";
      end if;
      Existing := Children (N.Box);
      if Existing /= Null_Pointer then
         Free_List (Existing);
         raise Backend_Error with "Set layout before creating content children";
      end if;
      if Mode = Grid then
         B := New_Grid;
      else
         B := New_Box (C.int (Boolean'Pos (Mode = Vertical)), C.int (Spacing));
      end if;
      if B = Null_Pointer then raise Backend_Error with "GTK: Container_Set_Layout failed"; end if;
      if Mode = Grid then
         Row_Spacing (B, C.unsigned (Spacing));
         Column_Spacing (B, C.unsigned (Spacing));
      end if;
      Border (B, C.unsigned (Padding));
      Destroy_Widget (N.Box);
      Pack (N.Layout_Host, B, 1, 1, 0);
      N.Box := B;
      N.Grid := Mode = Grid;
      N.Horizontal := Mode = Horizontal;
      N.Columns := Columns;
      N.Next_Cell := 0;
      Tree.Replace (Handle, N);
   end Local_Container_Set_Layout;
   -- Each property has a separate local provider. Replacing one property
   -- leaves the other properties and all other widgets untouched.
   procedure Apply_Style (Handle : Handle_Type; Property : Style_Property; Rule : String) is
      N : Node := Tree.Element (Handle);
      Context : constant Pointer := Style_Context (Style_Widget (N));
      Previous : constant Pointer := N.Providers (Property);
      Provider : Pointer := New_Css_Provider;
      Attached : Boolean := False;
      Was_Updating : constant Boolean := Updating_Text;
   begin
      if Provider = Null_Pointer then raise Backend_Error with "GTK CSS provider failed"; end if;
      if Load_Css (Provider, C.To_C ("* { " & Rule & " }"), -1, Null_Pointer) = 0 then
         raise Backend_Error with "GTK style failed";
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

   function CSS_Color (Color : Color_Type) return String is
     ("rgb(" & Color_Component'Image (Color.Red) & "," &
      Color_Component'Image (Color.Green) & "," &
      Color_Component'Image (Color.Blue) & ")");

   procedure Local_Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Background, "background-color: " & CSS_Color (Color) & "; background-image: none;");
      if Tree.Element (Handle).Kind = Panel then
         Event_Box_Visible (Tree.Element (Handle).Widget, 1);
      end if;
   end Local_Widget_Set_Background;
   procedure Local_Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Foreground, "color: " & CSS_Color (Color) & ";");
   end Local_Widget_Set_Foreground;
   procedure Local_Widget_Set_Font_Size (Driver : in out Native_State; Handle : Object_Handle; Size : Positive) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Font_Size, "font-size:" & Positive'Image (Size) & "pt;");
   end Local_Widget_Set_Font_Size;
   procedure Local_Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Object_Handle; Weight : Font_Weight_Type) is
      pragma Unreferenced (Driver);
   begin
      Apply_Style (Handle, Font_Weight, (if Weight = Bold then "font-weight: bold;" else "font-weight: normal;"));
   end Local_Widget_Set_Font_Weight;

   procedure Set_Widget_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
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
         when others => raise Backend_Error with "GTK: Set_Text failed";
      end case;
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
      N : constant Node := Tree.Element (Handle);
   begin
      case N.Kind is
         when Label => return C.Strings.Value (Label_Get (N.Widget));
         when Text_Entry => return C.Strings.Value (Entry_Get (N.Widget));
         when others => raise Backend_Error with "GTK: Get_Text failed";
      end case;
   end Get_Widget_Text;
   function Local_Label_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   function Local_Entry_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   procedure Local_Checkbox_Set_Checked (Driver : in out Native_State; Handle : Object_Handle; Checked : Boolean) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Checkbox then raise Backend_Error with "GTK: Checkbox_Set_Checked failed"; end if;
      Updating_Text := True;
      begin
         Toggle_Set (N.Widget, C.int (Boolean'Pos (Checked)));
      exception
         when others => Updating_Text := False; raise;
      end;
      Updating_Text := False;
   end Local_Checkbox_Set_Checked;
   function Local_Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Checkbox then raise Backend_Error with "GTK: Checkbox_Is_Checked failed"; end if;
      return Toggle_Get (N.Widget) /= 0;
   end Local_Checkbox_Is_Checked;
   function Selector_Widget (Handle : Handle_Type) return Pointer is
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Selector then raise Backend_Error with "GTK: Selector_Widget failed"; end if;
      return N.Widget;
   end Selector_Widget;
   procedure Local_Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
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
   end Local_Selector_Add_Item;
   procedure Local_Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle) is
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
   end Local_Selector_Clear_Items;
   procedure Set_Widget_Selection (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
      W : constant Pointer := N.Widget;
      Count : C.int;
   begin
      if N.Kind = Tab_Bar then
         Count := Notebook_Count (W);
         if Index = 0 then raise Backend_Error with "Invalid tab index"; end if;
      elsif N.Kind = Selector then
         Count := Model_Count (Combo_Model (W), Null_Pointer);
      else
         raise Backend_Error with "GTK: Set_Selected failed";
      end if;
      if Index > Natural (Count) then raise Backend_Error with "Invalid selection index"; end if;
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
   begin
      if Tree.Element (Handle).Kind = Tab_Bar then
         return Natural (Notebook_Get (Tree.Element (Handle).Widget) + 1);
      end if;
      return Natural (Combo_Get (Selector_Widget (Handle)) + 1);
   end Get_Widget_Selection;
   function Local_Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Local_Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Table_Node (Handle : Handle_Type) return Node is
      N : constant Node := Tree.Element (Handle);
   begin
      if N.Kind /= Table then raise Backend_Error with "GTK: Table_Node failed"; end if;
      return N;
   end Table_Node;
   -- GtkListStore owns the rows. A new empty store is needed when its
   -- column schema changes; Add_Column is only allowed on empty tables.
   procedure Local_Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive; Click_Event : Event_Id) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Count : constant Positive := Natural (View_Column_Count (N.Box)) + 1;
      -- The first model column is the optional row background.
      Types : Type_Array (1 .. Count + 1) := (others => G_Type_String);
      Store, Col, Renderer : Pointer := Null_Pointer;
      Status : C.int;
      Added_Event : Boolean := False;
   begin
      Store := New_Store (C.int (Count + 1), Types (1)'Address);
      if Store = Null_Pointer then raise Backend_Error with "GTK: Table_Add_Column failed"; end if;
      Col := New_Column;
      if Col = Null_Pointer then raise Backend_Error with "GTK: Table_Add_Column failed"; end if;
      Col := Ref_Sink (Col);
      Renderer := New_Renderer;
      if Renderer = Null_Pointer then raise Backend_Error with "GTK: Table_Add_Column failed"; end if;
      Column_Pack (Col, Renderer, 1);
      Column_Attribute (Col, Renderer, C.To_C ("text"), C.int (Count));
      Column_Attribute (Col, Renderer, C.To_C ("cell-background"), 0);
      Column_Title (Col, C.To_C (Title));
      Column_Sizing (Col, 2); -- GTK_TREE_VIEW_COLUMN_FIXED
      Column_Width (Col, C.int (Width));
      Column_Resizable (Col, 1);
      if Click_Event /= No_Event then
         Column_Clickable (Col, 1);
         if Connect (Col, C.To_C ("clicked"), Header_Click'Address, Null_Pointer, Null_Pointer, 0) = 0 then
            raise Backend_Error with "GTK: column signal connection failed";
         end if;
      end if;
      Tree (Handle).Headers.Append (Click_Event);
      Added_Event := True;
      Updating_Text := True;
      Status := View_Append (N.Box, Col);
      if Status <= 0 then raise Backend_Error with "GTK: Table_Add_Column failed"; end if;
      View_Set_Model (N.Box, Store);
      Updating_Text := False;
      Unref (Col);
      Unref (Store);
   exception
      when others =>
         Updating_Text := False;
         if Added_Event then Tree (Handle).Headers.Delete_Last; end if;
         if Col /= Null_Pointer then Unref (Col); end if;
         if Store /= Null_Pointer then Unref (Store); end if;
         raise;
   end Local_Table_Add_Column;
   procedure Local_Table_Set_Column_Title (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Title : String) is
      pragma Unreferenced (Driver);
      Col : constant Pointer := View_Column (Table_Node (Handle).Box, C.int (Column - 1));
   begin
      if Col = Null_Pointer then raise Backend_Error with "GTK: invalid table column"; end if;
      Column_Title (Col, C.To_C (Title));
   end Local_Table_Set_Column_Title;
   procedure Local_Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Col : constant Pointer := View_Column (N.Box, C.int (Column - 1));
   begin
      if Col = Null_Pointer then raise Backend_Error with "GTK: Table_Set_Column_Width failed"; end if;
      Column_Width (Col, C.int (Width));
   end Local_Table_Set_Column_Width;
   procedure Put_Cell (Model : Pointer; Iter : access Tree_Iter; Column : C.int; Text : String) is
      Value : aliased G_Value;
   begin
      if Value_Init (Value'Access, G_Type_String) = Null_Pointer then
         raise Backend_Error with "GTK: Put_Cell failed";
      end if;
      begin
         Value_String (Value'Access, C.To_C (Text));
         Store_Set (Model, Iter, Column, Value'Access);
      exception
         when others => Value_Unset (Value'Access); raise;
      end;
      Value_Unset (Value'Access);
   end Put_Cell;
   procedure Local_Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array) is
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
            Put_Cell (Model, Iter'Access, C.int (I - Cells'First + 1), To_String (Cells (I)));
         end loop;
      exception
         when others =>
            if Added then Status := Store_Remove (Model, Iter'Access); end if;
            Updating_Text := False;
            raise;
      end;
      Updating_Text := False;
   end Local_Table_Add_Row;
   procedure Find_Row (Model : Pointer; Row : Positive; Iter : access Tree_Iter) is
   begin
      if Model = Null_Pointer or else Nth_Iter (Model, Iter, Null_Pointer, C.int (Row - 1)) = 0 then
         raise Backend_Error with "GTK table row missing";
      end if;
   end Find_Row;
   procedure Local_Table_Set_Row_Background
     (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Color : Color_Type) is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
      Iter : aliased Tree_Iter;
      Hex : constant String := "0123456789ABCDEF";
      function Component (Value : Color_Component) return String is
        (Hex (Natural (Value) / 16 + 1) & Hex (Natural (Value) mod 16 + 1));
   begin
      Find_Row (Model, Row, Iter'Access);
      Updating_Text := True;
      Put_Cell (Model, Iter'Access, 0,
                "#" & Component (Color.Red) & Component (Color.Green) & Component (Color.Blue));
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Local_Table_Set_Row_Background;

   function Local_Table_Get_Selected_Row
     (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection;

   procedure Local_Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index) is
      N : constant Node := Table_Node (Handle);
      Model : constant Pointer := View_Model (N.Box);
      Iter : aliased Tree_Iter;
      Status : C.int;
      pragma Unreferenced (Status);
   begin
      Find_Row (Model, Row, Iter'Access);
      Updating_Text := True;
      if Local_Table_Get_Selected_Row (Driver, Handle) = Row then
         Unselect_All (N.Table_Selection);
      end if;
      Status := Store_Remove (Model, Iter'Access);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Local_Table_Remove_Row;
   procedure Local_Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String) is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Model : constant Pointer := View_Model (N.Box);
      Iter : aliased Tree_Iter;
   begin
      Find_Row (Model, Row, Iter'Access);
      Updating_Text := True;
      Put_Cell (Model, Iter'Access, C.int (Column), Text);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Local_Table_Set_Cell;
   function Local_Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
      Iter : aliased Tree_Iter;
      Value : aliased G_Value;
      S : C.Strings.chars_ptr;
   begin
      Find_Row (Model, Row, Iter'Access);
      Model_Get (Model, Iter'Access, C.int (Column), Value'Access);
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
   end Local_Table_Get_Cell;
   procedure Local_Table_Clear_Rows (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
   begin
      if Model = Null_Pointer then return; end if;
      Updating_Text := True;
      Store_Clear (Model);
      Updating_Text := False;
   exception
      when others => Updating_Text := False; raise;
   end Local_Table_Clear_Rows;
   procedure Local_Table_Set_Selected_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Selection) is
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
   end Local_Table_Set_Selected_Row;
   function Local_Table_Get_Selected_Row (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection is
      pragma Unreferenced (Driver);
      N : constant Node := Table_Node (Handle);
      Iter : aliased Tree_Iter;
      Path : Pointer := Null_Pointer;
      Index : Natural;
   begin
      if View_Model (N.Box) = Null_Pointer or else
         Selected_Iter (N.Table_Selection, Null_Pointer, Iter'Access) = 0 then return 0; end if;
      Path := Iter_Path (View_Model (N.Box), Iter'Access);
      if Path = Null_Pointer then raise Backend_Error with "GTK: Table_Get_Selected_Row failed"; end if;
      Index := Natural (Path_Indices (Path).all) + 1;
      Path_Free (Path);
      Path := Null_Pointer;
      return Index;
   exception
      when others =>
         if Path /= Null_Pointer then Path_Free (Path); end if;
         raise;
   end Local_Table_Get_Selected_Row;
   function Local_Table_Row_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
      pragma Unreferenced (Driver);
      Model : constant Pointer := View_Model (Table_Node (Handle).Box);
   begin
      if Model = Null_Pointer then return 0; end if;
      return Natural (Model_Count (Model, Null_Pointer));
   end Local_Table_Row_Count;
   function Local_Table_Column_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
      pragma Unreferenced (Driver);
   begin
      return Natural (View_Column_Count (Table_Node (Handle).Box));
   end Local_Table_Column_Count;
   Instance : aliased Native_State;

   procedure Local_Menu_Add_Separator (Driver : in out Native_State; Handle : Object_Handle) is
      pragma Unreferenced (Driver);
      N : constant Node := Tree.Element (Handle);
      W : Pointer;
   begin
      if N.Kind /= Menu then raise Backend_Error with "GTK: Menu_Add_Separator failed"; end if;
      W := New_Separator;
      if W = Null_Pointer then raise Backend_Error with "GTK: Menu_Add_Separator failed"; end if;
      Menu_Append (N.Box, W);
      Show_Widget (W);
   end Local_Menu_Add_Separator;
   procedure Schedule_Pending is
   begin
      if Idle = 0 and not Queue.Is_Empty then
         Idle := Idle_Add (Dispatch'Address, Null_Pointer);
         if Idle = 0 then raise Backend_Error with "GTK idle registration failed"; end if;
      end if;
   end Schedule_Pending;

   procedure Discard_Modal_Events is
      Curs : Events.Cursor := Queue.First;
      Next_Curs : Events.Cursor;
   begin
      while Events.Has_Element (Curs) loop
         Next_Curs := Events.Next (Curs);
         if Modal_Event /= null and then Modal_Event.all (Events.Element (Curs)) then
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
      Modal_Closing := False;
      Schedule_Pending;
      Show_All (W);
      R := Dialog_Run (W);
      Hide (W);
      Discard_Modal_Events;
      Modal_Widget := Null_Pointer;
      Modal_Closing := False;
      Check_Modal_Failure;
      return R;
   exception
      when others =>
         Hide (W);
         Discard_Modal_Events;
         Modal_Widget := Null_Pointer;
         Modal_Closing := False;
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
      Ignored := Value_Init (Values (1)'Access, Native_Message_Kind_Type);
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

   function Run_Message_Dialog (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type; Confirm : Boolean)
      return Dialog_Result_Type is
      pragma Unreferenced (Driver);
      W : Pointer := Null_Pointer;
      R : C.int;
      K : C.int;
   begin
      case Kind is
         when Information => K := 0;
         when Warning => K := 1;
         when Error => K := 3;
      end case;
      -- GTK_MESSAGE_QUESTION=2; GTK_BUTTONS_OK=1, YES_NO=4.
      W := New_Message ((if Confirm then 2 else K), (if Confirm then 4 else 1), Text);
      if W = Null_Pointer then raise Backend_Error with "GTK: Run_Message_Dialog failed"; end if;
      W := Ref_Sink (W);
      Transient_For (W, Tree.Element (Parent).Widget);
      Set_Title (W, C.To_C (Title));
      Dialog_Default (W, (if Confirm then -9 else Response_OK));
      R := Run_Widget_Modal (W);
      Destroy_Widget (W);
      Unref (W);
      W := Null_Pointer;
      return (if R = Response_OK or else R = Response_Yes then Accepted else Cancelled);
   exception
      when others =>
         if W /= Null_Pointer then Destroy_Widget (W); Unref (W); end if;
         raise;
   end Run_Message_Dialog;

   type File_Dialog_Mode is (Open_Mode, Save_Mode, Directory_Mode);

   function Run_File_Dialog (Driver : in out Native_State; Parent : Object_Handle;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Driver);
      W : Pointer := Null_Pointer;
      Path, UTF8 : C.Strings.chars_ptr := C.Strings.Null_Ptr;
      R : C.int;
      Value : Ada.Strings.Unbounded.Unbounded_String;
   begin
      W := New_File_Dialog (C.To_C (Title), Tree.Element (Parent).Widget,
                            C.int (File_Dialog_Mode'Pos (Mode)), Null_Pointer, Null_Pointer);
      if W = Null_Pointer then raise Backend_Error with "GTK: Run_File_Dialog failed"; end if;
      if Mode = Save_Mode then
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
         if Path = C.Strings.Null_Ptr then raise Backend_Error with "Missing selected filename"; end if;
         UTF8 := Filename_UTF8 (Path, -1, Null_Pointer, Null_Pointer, Null_Pointer);
         if UTF8 = C.Strings.Null_Ptr then raise Backend_Error with "Filename is not convertible to UTF-8"; end if;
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

   function To_Response (Result : Dialog_Result_Type) return C.int is
     (if Result = Accepted then Response_OK else Response_Cancel);

   procedure Local_Dialog_Add_Response_Button (Driver : in out Native_State; Handle : Object_Handle;
      Text : String; Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
      W : constant Pointer := Tree.Element (Handle).Widget;
      Button_Widget : constant Pointer := Dialog_Button (W, C.To_C (Text), To_Response (Result));
   begin
      if Button_Widget = Null_Pointer then raise Backend_Error with "GTK: Dialog_Add_Response_Button failed"; end if;
      if Result = Accepted then Dialog_Default (W, Response_OK); end if;
   end Local_Dialog_Add_Response_Button;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle)
      return Dialog_Result_Type is
      pragma Unreferenced (Driver);
      R : constant C.int := Run_Widget_Modal (Tree.Element (Handle).Widget);
   begin
      return (if R = Response_OK then Accepted else Cancelled);
   end Local_Dialog_Run_Modal;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Object_Handle;
      Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Modal_Widget /= Tree.Element (Handle).Widget or else Modal_Closing then
         raise Backend_Error with "Dialog is not active";
      end if;
      Dialog_Response (Modal_Widget, To_Response (Result));
      Modal_Closing := True;
   end Local_Dialog_End_Modal;
   procedure Local_Widget_Set_Minimum_Size
     (Handle : Object_Handle; Width, Height : Natural) is
      N : constant Node := Tree.Element (Handle);
   begin
      Size_Request (N.Widget,
                    (if Width = 0 then -1 else C.int (Width)),
                    (if Height = 0 then -1 else C.int (Height)));
   end Local_Widget_Set_Minimum_Size;

   procedure Local_Widget_Set_Expansion
     (Handle : Object_Handle; Horizontal, Vertical : Boolean) is
      N : constant Node := Tree.Element (Handle);
      H : constant C.int := C.int (Boolean'Pos (Horizontal));
      V : constant C.int := C.int (Boolean'Pos (Vertical));
      P : Node;
   begin
      if N.Kind not in Panel | Button | Label | Text_Entry | Checkbox |
        Selector | Table | Tab_Bar then
         return; -- native frame and notebook page geometry
      end if;
      P := Tree.Element (N.Parent);
      Set_Hexpand (N.Widget, H);
      Set_Vexpand (N.Widget, V);
      -- GTK_ALIGN_FILL = 0, GTK_ALIGN_START = 1.
      Set_Halign (N.Widget, 1 - H);
      Set_Valign (N.Widget, 1 - V);
      if not P.Grid then
         Set_Child_Packing (P.Box, N.Widget,
                            (if P.Horizontal then H else V), 1, 0, 0);
      end if;
   end Local_Widget_Set_Expansion;

   procedure Local_Set_Text_Alignment
     (Handle : Object_Handle; Alignment : Text_Alignment_Type) is
      N : constant Node := Tree.Element (Handle);
      X : constant C.C_float :=
        (case Alignment is when Left => 0.0, when Center => 0.5, when Right => 1.0);
   begin
      case N.Kind is
         when Label => Label_Alignment (N.Widget, X);
         when Button => Button_Alignment (N.Widget, X, 0.5);
         when others => raise Backend_Error with "Invalid text alignment target";
      end case;
   end Local_Set_Text_Alignment;

   procedure Local_Button_Set_Icon
     (Handle : Object_Handle; Data : Ada.Streams.Stream_Element_Array) is
      N : constant Node := Tree.Element (Handle);
      Loader, Pixbuf, Picture : Pointer := Null_Pointer;
      Closed : Boolean := False;
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      if Data'Length = 0 then
         Button_Image (N.Widget, Null_Pointer);
         return;
      end if;
      Loader := PNG_Loader (C.To_C ("png"), Null_Pointer);
      if Loader = Null_Pointer then
         raise Backend_Error with "GTK: PNG loader unavailable";
      end if;
      if Loader_Write (Loader, Data (Data'First)'Address,
                       C.size_t (Data'Length), Null_Pointer) = 0 then
         raise Backend_Error with "GTK: invalid PNG icon";
      end if;
      declare
         Status : constant C.int := Loader_Close (Loader, Null_Pointer);
      begin
         Closed := True;
         if Status = 0 then raise Backend_Error with "GTK: incomplete PNG icon"; end if;
      end;
      Pixbuf := Loader_Pixbuf (Loader);
      if Pixbuf = Null_Pointer then raise Backend_Error with "GTK: PNG has no image"; end if;
      Picture := New_Image (Pixbuf);
      if Picture = Null_Pointer then raise Backend_Error with "GTK: image allocation failed"; end if;
      Picture := Ref_Sink (Picture);
      Unref (Loader);
      Loader := Null_Pointer;
      Button_Image_Position (N.Widget, 0); -- GTK_POS_LEFT
      Button_Always_Show_Image (N.Widget, 1);
      Button_Image (N.Widget, Picture);
      Unref (Picture);
   exception
      when others =>
         if Picture /= Null_Pointer then Unref (Picture); end if;
         if Loader /= Null_Pointer then
            if not Closed then Ignored := Loader_Close (Loader, Null_Pointer); end if;
            Unref (Loader);
         end if;
         raise;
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
      if Loop_Active then raise Backend_Error with "Nested application loop"; end if;
      Local_Application_Run (Instance, H);
   end Application_Run;

   overriding procedure Application_Stop
     (Item : in out Native_Application) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Local_Application_Stop (Instance, H);
   end Application_Stop;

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
      if Modal_Widget = Tree.Element (H).Widget then
         raise Backend_Error with "Cannot add active dialog response button";
      end if;
      Local_Dialog_Add_Response_Button (Instance, H, Text, Result);
   end Dialog_Add_Response_Button;

   overriding function Dialog_Run_Modal
     (Item : in out Native_Dialog)
      return Dialog_Result_Type is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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
      if Stop_Requested or else Modal_Widget /= Null_Pointer or else Native_Modal /= Null_Pointer then
         raise Backend_Error with "Nested modal dialog";
      end if;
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

end NAT.GUI.Backend.GTK;
