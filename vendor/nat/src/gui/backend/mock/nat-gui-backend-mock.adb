with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Ada.Containers.Ordered_Sets;
package body NAT.GUI.Backend.Mock is
   -- Implementation-local widget classification.
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);

   Emit_Event : Event_Handler := null;
   Fault : Fault_Type := None;
   Reentry : Reentry_Handler := null;
   Queued : Event_Id := No_Event;
   procedure Queue_Click (Event : Event_Id) is
   begin
      Queued := Event;
   end Queue_Click;
   procedure Inject (Fault : Fault_Type; Action : Reentry_Handler := null) is
   begin
      if Fault in Reentrant_Create | Reentrant_Destroy and then Action = null then
         raise Backend_Error with "Reentry action required";
      end if;
      NAT.GUI.Backend.Mock.Fault := Fault;
      Reentry := Action;
   end Inject;

   procedure Trigger_Reentry (Expected : Fault_Type) is
      Action : constant Reentry_Handler := Reentry;
   begin
      if Fault = Expected then
         Fault := None;
         Reentry := null;
         Action.all (System.Null_Address);
      end if;
   end Trigger_Reentry;
   procedure Trigger (Expected : Fault_Type) is
   begin
      if Fault = Expected then
         Fault := None;
         Reentry := null;
         raise Backend_Error with "Injected backend failure";
      end if;
   end Trigger;
   package Handles is new Ada.Containers.Ordered_Sets (Handle_Type);
   package Modal_Events is new Ada.Containers.Vectors (Positive, Event_Id);
   Modal_Queue : Modal_Events.Vector;
   Next_Result : Dialog_Result_Type := Cancelled;
   Next_Path : Ada.Strings.Unbounded.Unbounded_String;
   Current_Modal : Handle_Type := No_Handle;
   Standard_Modal, Running, Stop_Requested : Boolean := False;
   Modal_Result : Dialog_Result_Type := Cancelled;
   Modal_Ended : Boolean := False;

   procedure Set_Dialog_Result (Result : Dialog_Result_Type) is
   begin
      Next_Result := Result;
   end Set_Dialog_Result;
   procedure Set_Dialog_Path (Path : String) is
   begin
      Next_Path := Ada.Strings.Unbounded.To_Unbounded_String (Path);
   end Set_Dialog_Path;
   procedure Queue_Modal_Click (Event : Event_Id) is
   begin
      Modal_Queue.Append (Event);
   end Queue_Modal_Click;
   procedure Dispatch_Modal_Queue is
      Event : Event_Id;
   begin
      while not Modal_Queue.Is_Empty and not Modal_Ended and not Stop_Requested loop
         Event := Modal_Queue.First_Element;
         Modal_Queue.Delete_First;
         if Emit_Event /= null then Emit_Event.all (Event); end if;
      end loop;
      Modal_Queue.Clear;
   exception
      when others => Modal_Queue.Clear; raise;
   end Dispatch_Modal_Queue;
   use Ada.Strings.Unbounded;
   package Texts is new Ada.Containers.Ordered_Maps (Handle_Type, Unbounded_String);
   package Item_Lists is new Ada.Containers.Vectors (Positive, Unbounded_String);
   type Selector_Data is record
      Items : Item_Lists.Vector;
      Selected : Natural := 0;
   end record;
   package Tab_Handles is new Ada.Containers.Vectors (Positive, Handle_Type);
   type Tab_Data is record
      Pages : Tab_Handles.Vector;
      Selected : Natural := 0;
   end record;
   package Tab_Values is new Ada.Containers.Ordered_Maps (Handle_Type, Tab_Data);
   package Selector_Values is new Ada.Containers.Ordered_Maps (Handle_Type, Selector_Data);
   -- Only the mock needs an Ada representation of table cells.
   type Row_Data is record
      Values : Item_Lists.Vector;
      Background : Color_Type := (others => 0);
      Has_Background : Boolean := False;
   end record;
   package Rows is new Ada.Containers.Vectors (Positive, Row_Data);
   type Table_Data is record
      Columns : Natural := 0;
      Titles : Item_Lists.Vector;
      Column_Events : Modal_Events.Vector;
      Cells : Rows.Vector;
      Selected : Natural := 0;
   end record;
   package Table_Values is new Ada.Containers.Ordered_Maps (Handle_Type, Table_Data);
   package Style_Maps is new Ada.Containers.Ordered_Maps (Handle_Type, Style_Data);
   type Parent_Data is record
      Parent : Handle_Type;
      Kind : Kind_Type;
   end record;
   package Parent_Maps is new Ada.Containers.Ordered_Maps (Handle_Type, Parent_Data);
   type Native_State is record
      Parents : Parent_Maps.Map;
      Last : Handle_Type := 0;
      Last_Created : Handle_Type := 0;
      Event, Activation : Event_Id := No_Event;
      Reuse : Handle_Type := No_Handle;
      Live : Handles.Set;
      Text_Values : Texts.Map;
      Checked_Values : Handles.Set;
      Checkboxes : Handles.Set;
      Selectors : Selector_Values.Map;
      Tabs : Tab_Values.Map;
      Tables_Data : Table_Values.Map;
      Style_Values : Style_Maps.Map;
   end record;
   procedure Local_Driver_Set_Event_Callbacks
     (Driver : in out Native_State;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is
      pragma Unreferenced (Driver, Belongs_To_Active_Dialog);
   begin
      Emit_Event := Emit;
   end Local_Driver_Set_Event_Callbacks;
   function Create_Widget (Driver : in out Native_State; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural; Event, Activate_Event : Event_Id; Checked : Boolean := False; Expand : Boolean := True) return Object_Handle is
      pragma Unreferenced (Width, Height, Expand);
      Added_Parent : Boolean := False;
   begin
      Trigger (Create_Failure);
      Trigger_Reentry (Reentrant_Create);
      if Kind = Application then
         if not Driver.Live.Is_Empty then
            raise Backend_Error with "Application already exists";
         end if;
      elsif not Driver.Live.Contains (Parent) then
         raise Backend_Error with "Invalid mock parent";
      end if;
      if Kind = Menu_Bar then
         for Child of Driver.Parents loop
            if Child.Parent = Parent and then Child.Kind = Menu_Bar then
               raise Backend_Error with "Window already has a menu bar";
            end if;
         end loop;
      end if;
      if Driver.Reuse /= No_Handle then
         Driver.Last_Created := Driver.Reuse;
         Driver.Reuse := No_Handle;
      else
         Driver.Last := Driver.Last + 1;
         Driver.Last_Created := Driver.Last;
      end if;
      Driver.Live.Insert (Driver.Last_Created);
      begin
         Driver.Parents.Insert (Driver.Last_Created, (Parent => Parent, Kind => Kind));
         Added_Parent := True;
      exception
         when others =>
            Driver.Live.Delete (Driver.Last_Created);
            raise;
      end;
      if Kind = Label or else Kind = Text_Entry then
         begin
            Driver.Text_Values.Insert (Driver.Last_Created, To_Unbounded_String (Text));
         exception
            when others => Driver.Live.Delete (Driver.Last_Created); raise;
         end;
      end if;
      if Kind = Checkbox then
         begin
            Driver.Checkboxes.Insert (Driver.Last_Created);
            if Checked then Driver.Checked_Values.Insert (Driver.Last_Created); end if;
         exception
            when others =>
               Driver.Checkboxes.Exclude (Driver.Last_Created);
               Driver.Checked_Values.Exclude (Driver.Last_Created);
               Driver.Live.Delete (Driver.Last_Created);
               raise;
         end;
      end if;
      if Kind = Selector then
         begin
            Driver.Selectors.Insert (Driver.Last_Created, Selector_Data'(others => <>));
         exception
            when others => Driver.Live.Delete (Driver.Last_Created); raise;
         end;
      end if;
      if Kind = Tab_Bar or else Kind = Tab then
         begin
            if Kind = Tab_Bar then
               Driver.Tabs.Insert (Driver.Last_Created, Tab_Data'(others => <>));
            else
               Driver.Tabs (Parent).Pages.Append (Driver.Last_Created);
               if Driver.Tabs (Parent).Selected = 0 then
                  Driver.Tabs (Parent).Selected := 1;
               end if;
            end if;
         exception
            when others => Driver.Live.Delete (Driver.Last_Created); raise;
         end;
      end if;
      if Kind = Table then
         begin
            Driver.Tables_Data.Insert (Driver.Last_Created, Table_Data'(others => <>));
         exception
            when others => Driver.Live.Delete (Driver.Last_Created); raise;
         end;
      end if;
      Driver.Event := Event;
      Driver.Activation := Activate_Event;
      return Driver.Last_Created;
   exception
      when others =>
         if Added_Parent then Driver.Parents.Exclude (Driver.Last_Created); end if;
         raise;
   end Create_Widget;

   procedure Local_Object_Destroy (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      Trigger (Destroy_Failure);
      Trigger_Reentry (Reentrant_Destroy);
      for T of Driver.Tabs loop
         declare
            Index : constant Natural := T.Pages.Find_Index (Handle);
         begin
            if Index /= 0 then
               T.Pages.Delete (Index);
               if T.Pages.Is_Empty then T.Selected := 0;
               elsif T.Selected > Index then T.Selected := T.Selected - 1;
               elsif T.Selected = Index then
                  T.Selected := Natural'Min (Index, Natural (T.Pages.Length));
               end if;
               exit;
            end if;
         end;
      end loop;
      Driver.Tabs.Exclude (Handle);
      Driver.Tables_Data.Exclude (Handle);
      Driver.Selectors.Exclude (Handle);
      Driver.Checkboxes.Exclude (Handle);
      Driver.Checked_Values.Exclude (Handle);
      Driver.Text_Values.Exclude (Handle);
      Driver.Style_Values.Exclude (Handle);
      Driver.Parents.Exclude (Handle);
      Driver.Live.Delete (Handle);
      if Driver.Live.Is_Empty then
         Modal_Queue.Clear;
         Next_Result := Cancelled;
         Next_Path := Null_Unbounded_String;
      end if;
   end Local_Object_Destroy;
   procedure Local_Widget_Show (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: Widget_Show failed"; end if;
   end Local_Widget_Show;
   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then
         raise Backend_Error with "Mock: Application_Run failed";
      end if;
      Running := True;
      Stop_Requested := False;
      if Queued /= No_Event then
         declare
            Event : constant Event_Id := Queued;
         begin
            Queued := No_Event;
            if Emit_Event /= null then Emit_Event.all (Event); end if;
         end;
      end if;
      Running := False;
      if Stop_Requested then Queued := No_Event; end if;
      Stop_Requested := False;
   exception
      when others =>
         Running := False;
         if Stop_Requested then Queued := No_Event; end if;
         Stop_Requested := False;
         raise;
   end Local_Application_Run;

   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then
         raise Backend_Error with "Mock: Application_Stop failed";
      end if;
      if not Running or else Stop_Requested then return; end if;
      Stop_Requested := True;
      Queued := No_Event;
      if Current_Modal /= No_Handle and then not Modal_Ended then
         Modal_Result := Cancelled;
         Modal_Ended := True;
      end if;
   end Local_Application_Stop;
   procedure Local_Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
      Mode : Layout_Type; Padding, Spacing : Natural; Columns : Positive) is
      pragma Unreferenced (Mode, Padding, Spacing, Columns);
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: invalid layout container"; end if;
      for Child of Driver.Parents loop
         if Child.Parent = Handle and then Child.Kind not in Menu_Bar | Dialog then
            raise Backend_Error with "Set layout before creating content children";
         end if;
      end loop;
   end Local_Container_Set_Layout;
   procedure Ensure_Style (Driver : in out Native_State; Handle : Handle_Type) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: Ensure_Style failed"; end if;
      if not Driver.Style_Values.Contains (Handle) then
         Driver.Style_Values.Insert (Handle, Style_Data'(others => <>));
      end if;
   end Ensure_Style;

   procedure Local_Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Background := Color;
   end Local_Widget_Set_Background;
   procedure Local_Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Foreground := Color;
   end Local_Widget_Set_Foreground;
   procedure Local_Widget_Set_Font_Size (Driver : in out Native_State; Handle : Object_Handle; Size : Positive) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Size := Size;
   end Local_Widget_Set_Font_Size;
   procedure Local_Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Object_Handle; Weight : Font_Weight_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Weight := Weight;
   end Local_Widget_Set_Font_Weight;
   procedure Set_Widget_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Driver.Text_Values.Replace (Handle, To_Unbounded_String (Text));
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
   begin
      return To_String (Driver.Text_Values.Element (Handle));
   end Get_Widget_Text;
   function Local_Label_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   function Local_Entry_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   procedure Local_Checkbox_Set_Checked (Driver : in out Native_State; Handle : Object_Handle; Checked : Boolean) is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Mock: Checkbox_Set_Checked failed"; end if;
      if Checked then Driver.Checked_Values.Include (Handle);
      else Driver.Checked_Values.Exclude (Handle); end if;
   end Local_Checkbox_Set_Checked;
   function Local_Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Mock: Checkbox_Is_Checked failed"; end if;
      return Driver.Checked_Values.Contains (Handle);
   end Local_Checkbox_Is_Checked;
   procedure Local_Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Mock: Selector_Add_Item failed"; end if;
      Driver.Selectors (Handle).Items.Append (To_Unbounded_String (Text));
   end Local_Selector_Add_Item;
   procedure Local_Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Mock: Selector_Clear_Items failed"; end if;
      Driver.Selectors (Handle).Items.Clear;
      Driver.Selectors (Handle).Selected := 0;
   end Local_Selector_Clear_Items;
   procedure Set_Widget_Selection (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection) is
   begin
      if Driver.Tabs.Contains (Handle) then
         if Index = 0 or else Index > Natural (Driver.Tabs (Handle).Pages.Length) then
            raise Backend_Error with "Invalid tab index";
         end if;
         Driver.Tabs (Handle).Selected := Index;
         return;
      end if;
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Mock: Set_Selected failed"; end if;
      if Index > Natural (Driver.Selectors (Handle).Items.Length) then
         raise Backend_Error with "Invalid selection index";
      end if;
      Driver.Selectors (Handle).Selected := Index;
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
   begin
      if Driver.Tabs.Contains (Handle) then
         return Driver.Tabs (Handle).Selected;
      end if;
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Mock: Get_Selected failed"; end if;
      return Driver.Selectors (Handle).Selected;
   end Get_Widget_Selection;
   function Local_Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Local_Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection is
     (Get_Widget_Selection (Driver, Handle));
   procedure Local_Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive; Click_Event : Event_Id) is
      pragma Unreferenced (Width);
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Titles.Append (To_Unbounded_String (Title));
      T.Column_Events.Append (Click_Event);
      T.Columns := T.Columns + 1;
   end Local_Table_Add_Column;
   procedure Local_Table_Set_Column_Title (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Title : String) is
   begin
      Driver.Tables_Data (Handle).Titles.Replace_Element (Column, To_Unbounded_String (Title));
   end Local_Table_Set_Column_Title;
   procedure Local_Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive) is
      pragma Unreferenced (Driver, Handle, Column, Width);
   begin
      null;
   end Local_Table_Set_Column_Width;
   procedure Local_Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array) is
      Row : Row_Data;
   begin
      for Cell of Cells loop
         Row.Values.Append (Cell);
      end loop;
      Driver.Tables_Data (Handle).Cells.Append (Row);
   end Local_Table_Add_Row;
   procedure Local_Table_Set_Row_Background (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Color : Color_Type) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
      R : constant Rows.Reference_Type := T.Cells.Reference (Row);
   begin
      R.Background := Color;
      R.Has_Background := True;
   end Local_Table_Set_Row_Background;
   procedure Local_Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Cells.Delete (Row);
      if T.Selected = Row then T.Selected := 0;
      elsif T.Selected > Row then T.Selected := T.Selected - 1; end if;
   end Local_Table_Remove_Row;
   procedure Local_Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
      R : constant Rows.Reference_Type := T.Cells.Reference (Row);
   begin
      Item_Lists.Replace_Element (R.Values, Column, To_Unbounded_String (Text));
   end Local_Table_Set_Cell;
   function Local_Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String is
      T : constant Table_Values.Constant_Reference_Type := Driver.Tables_Data.Constant_Reference (Handle);
      R : constant Rows.Constant_Reference_Type := T.Cells.Constant_Reference (Row);
   begin
      return To_String (Item_Lists.Element (R.Values, Column));
   end Local_Table_Get_Cell;
   procedure Local_Table_Clear_Rows (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      Driver.Tables_Data (Handle).Cells.Clear;
      Driver.Tables_Data (Handle).Selected := 0;
   end Local_Table_Clear_Rows;
   function Local_Table_Row_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
   begin
      return Natural (Driver.Tables_Data (Handle).Cells.Length);
   end Local_Table_Row_Count;
   function Local_Table_Column_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
   begin
      return Driver.Tables_Data (Handle).Columns;
   end Local_Table_Column_Count;
   procedure Local_Table_Set_Selected_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Selection) is
   begin
      Driver.Tables_Data (Handle).Selected := Row;
   end Local_Table_Set_Selected_Row;
   function Local_Table_Get_Selected_Row (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection is
   begin
      return Driver.Tables_Data (Handle).Selected;
   end Local_Table_Get_Selected_Row;
   procedure Local_Menu_Add_Separator (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      -- A separator is not an independently addressable widget.
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: Menu_Add_Separator failed"; end if;
   end Local_Menu_Add_Separator;
   function Take_Dialog_Result (Driver : in out Native_State; Parent : Object_Handle)
      return Dialog_Result_Type is
      Result : constant Dialog_Result_Type := Next_Result;
   begin
      if not Driver.Live.Contains (Parent) then raise Backend_Error with "Mock: Take_Dialog_Result failed"; end if;
      Next_Result := Cancelled;
      Standard_Modal := True;
      Dispatch_Modal_Queue;
      Standard_Modal := False;
      return (if Stop_Requested then Cancelled else Result);
   exception
      when others => Standard_Modal := False; raise;
   end Take_Dialog_Result;

   function Take_Dialog_Path (Driver : in out Native_State; Parent : Object_Handle)
      return String is
      Result : constant String := To_String (Next_Path);
   begin
      if not Driver.Live.Contains (Parent) then raise Backend_Error with "Mock: Take_Dialog_Path failed"; end if;
      Next_Path := Null_Unbounded_String;
      Standard_Modal := True;
      Dispatch_Modal_Queue;
      Standard_Modal := False;
      return (if Stop_Requested then "" else Result);
   exception
      when others => Standard_Modal := False; raise;
   end Take_Dialog_Path;

   procedure Local_Dialog_Show_Message (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type) is
      pragma Unreferenced (Title, Text, Kind);
      Ignored : constant Dialog_Result_Type := Take_Dialog_Result (Driver, Parent);
      pragma Unreferenced (Ignored);
   begin
      null;
   end Local_Dialog_Show_Message;

   function Local_Dialog_Confirm (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String) return Boolean is
      pragma Unreferenced (Title, Text);
   begin
      return Take_Dialog_Result (Driver, Parent) = Accepted;
   end Local_Dialog_Confirm;

   function Local_Dialog_Select_File (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
      pragma Unreferenced (Title);
   begin
      return Take_Dialog_Path (Driver, Parent);
   end Local_Dialog_Select_File;

   function Local_Dialog_Select_Save_Path (Driver : in out Native_State; Parent : Object_Handle;
      Title, Default_Name : String) return String is
      pragma Unreferenced (Title, Default_Name);
   begin
      return Take_Dialog_Path (Driver, Parent);
   end Local_Dialog_Select_Save_Path;

   function Local_Dialog_Select_Directory (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
      pragma Unreferenced (Title);
   begin
      return Take_Dialog_Path (Driver, Parent);
   end Local_Dialog_Select_Directory;

   procedure Local_Dialog_Add_Response_Button (Driver : in out Native_State; Handle : Object_Handle;
      Text : String; Result : Dialog_Result_Type) is
      pragma Unreferenced (Text, Result);
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: Dialog_Add_Response_Button failed"; end if;
   end Local_Dialog_Add_Response_Button;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle)
      return Dialog_Result_Type is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Mock: Dialog_Run_Modal failed"; end if;
      Current_Modal := Handle;
      Modal_Result := Next_Result;
      Next_Result := Cancelled;
      Modal_Ended := False;
      Dispatch_Modal_Queue;
      Current_Modal := No_Handle;
      Modal_Ended := False;
      return Modal_Result;
   exception
      when others =>
         Current_Modal := No_Handle;
         Modal_Ended := False;
         raise;
   end Local_Dialog_Run_Modal;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Object_Handle;
      Result : Dialog_Result_Type) is
   begin
      if not Driver.Live.Contains (Handle) or else Handle /= Current_Modal or else Modal_Ended then
         raise Backend_Error with "Mock: Dialog_End_Modal failed";
      end if;
      Modal_Result := Result;
      Modal_Ended := True;
   end Local_Dialog_End_Modal;

   Instance : aliased Native_State;
   function Last_Handle return Handle_Type is (Instance.Last_Created);
   function Column_Event (Handle : Handle_Type; Column : Positive) return Event_Id is
     (Instance.Tables_Data (Handle).Column_Events.Element (Column));
   function Column_Title (Handle : Handle_Type; Column : Positive) return String is
     (To_String (Instance.Tables_Data (Handle).Titles.Element (Column)));
   function Last_Event return Event_Id is (Instance.Event);
   function Last_Activation return Event_Id is (Instance.Activation);
   procedure Reuse_Next_Handle (Handle : Handle_Type) is
   begin
      if Handle = No_Handle or else Instance.Live.Contains (Handle) then
         raise Backend_Error with "Invalid reusable handle";
      end if;
      Instance.Reuse := Handle;
   end Reuse_Next_Handle;
   procedure Click (Event : Event_Id) is
   begin
      if not Stop_Requested and then Emit_Event /= null then Emit_Event.all (Event); end if;
   end Click;
   function Style_Of (Handle : Handle_Type) return Style_Data is
   begin
      if not Instance.Live.Contains (Handle) then raise Backend_Error with "Mock: Style_Of failed"; end if;
      if Instance.Style_Values.Contains (Handle) then
         return Instance.Style_Values.Element (Handle);
      end if;
      return (others => <>);
   end Style_Of;
   function Style_Count return Natural is (Natural (Instance.Style_Values.Length));
   function Live_Count return Natural is (Natural (Instance.Live.Length));

   -- Typed objects adapt the native implementation. No handle escapes this package.
   type Native_Object is abstract limited new Object_Type with record
      Handle : Handle_Type := No_Handle;
   end record;
   overriding procedure Object_Destroy
     (Item : in out Native_Object);
   overriding function Object_Is_Alive
     (Item : Native_Object)
      return Boolean;

   type Native_Widget is abstract new Native_Object and Widget_Type with record
      Minimum_Width, Minimum_Height : Natural := 0;
      Expansion_Set, Expand_Horizontal, Expand_Vertical : Boolean := False;
   end record;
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

   package Icon_Bytes is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Ada.Streams.Stream_Element,
      "=" => Ada.Streams."=");

   type Native_Button is new Native_Widget and Button_Type with record
      Alignment_Value : Text_Alignment_Type := Center;
      Icon : Icon_Bytes.Vector;
   end record;
   overriding procedure Button_Set_Text_Alignment
     (Item : in out Native_Button;
      Alignment : Text_Alignment_Type);
   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array);
   overriding procedure Object_Destroy (Item : in out Native_Button);

   type Native_Label is new Native_Widget and Label_Type with record
      Alignment_Value : Text_Alignment_Type := Center;
   end record;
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
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Item.Minimum_Width := Width;
      Item.Minimum_Height := Height;
   end Widget_Set_Minimum_Size;

   overriding procedure Widget_Set_Expansion
     (Item : in out Native_Widget;
      Horizontal, Vertical : Boolean) is
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Item.Expansion_Set := True;
      Item.Expand_Horizontal := Horizontal;
      Item.Expand_Vertical := Vertical;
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
      if Running or else Standard_Modal or else Current_Modal /= No_Handle then
         raise Backend_Error with "Nested application loop";
      end if;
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
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Item.Alignment_Value := Alignment;
   end Button_Set_Text_Alignment;

   overriding procedure Object_Destroy (Item : in out Native_Button) is
   begin
      Object_Destroy (Native_Object (Item));
      Item.Icon := Icon_Bytes.Empty_Vector;
   end Object_Destroy;

   -- Mock checks encoded framing and checksums, but does not decompress pixels.
   procedure Check_PNG (Data : Ada.Streams.Stream_Element_Array) is
      use Ada.Streams;
      type U32 is mod 2 ** 32;
      Signature : constant Stream_Element_Array := (137, 80, 78, 71, 13, 10, 26, 10);
      Size : constant Stream_Element_Offset := Data'Length;
      P : Stream_Element_Offset := 8;
      Has_Header, Has_Data : Boolean := False;

      function Byte_At (Offset : Stream_Element_Offset) return U32 is
        (U32 (Data (Data'First + Offset)));

      function Read_U32 (Offset : Stream_Element_Offset) return U32 is
        (Byte_At (Offset) * 16#1000000# + Byte_At (Offset + 1) * 16#10000# +
         Byte_At (Offset + 2) * 256 + Byte_At (Offset + 3));

      procedure Invalid is
      begin
         raise Backend_Error with "Mock: invalid PNG icon";
      end Invalid;
   begin
      if Size < 8 or else Data (Data'First .. Data'First + 7) /= Signature then
         Invalid;
      end if;
      while Size - P >= 12 loop
         declare
            Length : constant U32 := Read_U32 (P);
            Code : constant U32 := Read_U32 (P + 4);
            Last : Stream_Element_Offset;
            CRC : U32 := 16#FFFFFFFF#;
         begin
            if Long_Long_Integer (Length) > Long_Long_Integer (Size - P - 12) then Invalid; end if;
            Last := P + 8 + Stream_Element_Offset (Length);
            for I in P + 4 .. Last - 1 loop
               CRC := CRC xor Byte_At (I);
               for Bit in 1 .. 8 loop
                  CRC := (CRC / 2) xor (if (CRC and 1) /= 0 then 16#EDB88320# else 0);
               end loop;
            end loop;
            if (not CRC) /= Read_U32 (Last) then Invalid; end if;
            if not Has_Header then
               if Code /= 16#49484452# or else Length /= 13
                 or else Read_U32 (P + 8) = 0 or else Read_U32 (P + 12) = 0 then
                  Invalid;
               end if;
               Has_Header := True;
            elsif Code = 16#49484452# then
               Invalid; -- duplicate IHDR
            elsif Code = 16#49444154# then
               Has_Data := True;
            elsif Code = 16#49454E44# then
               if Length = 0 and Has_Data and Last + 4 = Size then return; end if;
               Invalid;
            end if;
            P := Last + 4;
         end;
      end loop;
      Invalid;
   end Check_PNG;

   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array) is
      New_Icon : Icon_Bytes.Vector;
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      if Data'Length /= 0 then
         Check_PNG (Data);
         for B of Data loop New_Icon.Append (B); end loop;
      end if;
      Item.Icon.Move (New_Icon);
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
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Item.Alignment_Value := Alignment;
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
      if Current_Modal = H then
         raise Backend_Error with "Cannot add active dialog response button";
      end if;
      Local_Dialog_Add_Response_Button (Instance, H, Text, Result);
   end Dialog_Add_Response_Button;

   overriding function Dialog_Run_Modal
     (Item : in out Native_Dialog)
      return Dialog_Result_Type is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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
      if Stop_Requested or else Standard_Modal or else Current_Modal /= No_Handle then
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

end NAT.GUI.Backend.Mock;
