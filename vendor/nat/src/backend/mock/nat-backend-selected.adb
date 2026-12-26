with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Ada.Containers.Ordered_Sets;
with NAT.Core.Lifetime;
with System;
package body NAT.Backend.Selected is
   Fault : Fault_Type := None;
   Queued : Event_Id := No_Event;
   procedure Queue_Click (Event : Event_Id) is
   begin
      Queued := Event;
   end Queue_Click;
   procedure Inject (Fault : Fault_Type) is
   begin
      NAT.Backend.Selected.Fault := Fault;
   end Inject;
   procedure Trigger (Expected : Fault_Type) is
   begin
      if Fault = Expected then
         Fault := None;
         raise GUI_Error with "Injected backend failure";
      end if;
   end Trigger;
   package Handles is new Ada.Containers.Ordered_Sets (Handle_Type);
   package Modal_Events is new Ada.Containers.Vectors (Positive, Event_Id);
   Modal_Queue : Modal_Events.Vector;
   Next_Result : Dialogs.Dialog_Result_Type := Dialogs.Cancelled;
   Next_Path : Ada.Strings.Unbounded.Unbounded_String;
   Current_Modal : Handle_Type := No_Handle;
   Modal_Result : Dialogs.Dialog_Result_Type := Dialogs.Cancelled;
   Modal_Ended : Boolean := False;

   procedure Set_Dialog_Result (Result : Dialogs.Dialog_Result_Type) is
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
      while not Modal_Queue.Is_Empty and not Modal_Ended loop
         Event := Modal_Queue.First_Element;
         Modal_Queue.Delete_First;
         NAT.Core.Lifetime.Dispatch_Click (Event);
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
   package Rows is new Ada.Containers.Vectors
     (Positive, Item_Lists.Vector, Item_Lists."=");
   type Table_Data is record
      Columns : Natural := 0;
      Cells : Rows.Vector;
      Selected : Natural := 0;
   end record;
   package Table_Values is new Ada.Containers.Ordered_Maps (Handle_Type, Table_Data);
   package Style_Maps is new Ada.Containers.Ordered_Maps (Handle_Type, Style_Data);
   type Mock_Type is new Driver_Type with record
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
   overriding function Message_Dialog (Driver : in out Mock_Type; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type;
   overriding function File_Dialog (Driver : in out Mock_Type; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String;
   overriding procedure Dialog_Add_Button (Driver : in out Mock_Type; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type);
   overriding function Show_Modal (Driver : in out Mock_Type; Handle : Handle_Type) return Dialogs.Dialog_Result_Type;
   overriding procedure End_Modal (Driver : in out Mock_Type; Handle : Handle_Type; Result : Dialogs.Dialog_Result_Type);
   overriding procedure Menu_Add_Separator (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding procedure Table_Add_Column (Driver : in out Mock_Type; Handle : Handle_Type; Title : String; Width : Positive);
   overriding procedure Table_Set_Column_Width (Driver : in out Mock_Type; Handle : Handle_Type; Column, Width : Positive);
   overriding procedure Table_Add_Row (Driver : in out Mock_Type; Handle : Handle_Type; Cells : Tables.Cell_Array);
   overriding procedure Table_Remove_Row (Driver : in out Mock_Type; Handle : Handle_Type; Row : Positive);
   overriding procedure Table_Set_Cell (Driver : in out Mock_Type; Handle : Handle_Type; Row, Column : Positive; Text : String);
   overriding function Table_Get_Cell (Driver : in out Mock_Type; Handle : Handle_Type; Row, Column : Positive) return String;
   overriding procedure Table_Clear (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding function Table_Row_Count (Driver : in out Mock_Type; Handle : Handle_Type) return Natural;
   overriding function Table_Column_Count (Driver : in out Mock_Type; Handle : Handle_Type) return Natural;
   overriding procedure Table_Select_Row (Driver : in out Mock_Type; Handle : Handle_Type; Row : Natural);
   overriding function Table_Selected_Row (Driver : in out Mock_Type; Handle : Handle_Type) return Natural;
   overriding procedure Add_Item (Driver : in out Mock_Type; Handle : Handle_Type; Text : String);
   overriding procedure Clear_Items (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding procedure Set_Selected (Driver : in out Mock_Type; Handle : Handle_Type; Index : Natural);
   overriding function Get_Selected (Driver : in out Mock_Type; Handle : Handle_Type) return Natural;
   overriding procedure Set_Checked (Driver : in out Mock_Type; Handle : Handle_Type; Checked : Boolean);
   overriding function Is_Checked (Driver : in out Mock_Type; Handle : Handle_Type) return Boolean;
   overriding procedure Set_Text (Driver : in out Mock_Type; Handle : Handle_Type; Text : String);
   overriding function Get_Text (Driver : in out Mock_Type; Handle : Handle_Type) return String;
   overriding procedure Set_Background (Driver : in out Mock_Type; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Foreground (Driver : in out Mock_Type; Handle : Handle_Type; Color : Styles.Color_Type);
   overriding procedure Set_Font_Size (Driver : in out Mock_Type; Handle : Handle_Type; Size : Positive);
   overriding procedure Set_Font_Weight (Driver : in out Mock_Type; Handle : Handle_Type; Weight : Styles.Font_Weight_Type);
   overriding procedure Set_Layout (Driver : in out Mock_Type; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural);
   overriding function Create (Driver : in out Mock_Type; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural; Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type;
   overriding procedure Destroy (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding procedure Show (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding procedure Run (Driver : in out Mock_Type; Handle : Handle_Type);
   overriding function Create (Driver : in out Mock_Type; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural; Event, Activate_Event : Event_Id; Expand : Boolean := True) return Handle_Type is
      pragma Unreferenced (Height, Expand);
   begin
      Trigger (Create_Failure);
      if Fault = Reentrant_Create then
         Fault := None;
         NAT.Core.Lifetime.Destroy (System.Null_Address);
      end if;
      if Kind /= Application and then not Driver.Live.Contains (Parent) then
         raise GUI_Error with "Invalid mock parent";
      end if;
      if Driver.Reuse /= No_Handle then
         Driver.Last_Created := Driver.Reuse;
         Driver.Reuse := No_Handle;
      else
         Driver.Last := Driver.Last + 1;
         Driver.Last_Created := Driver.Last;
      end if;
      Driver.Live.Insert (Driver.Last_Created);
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
            if Width /= 0 then Driver.Checked_Values.Insert (Driver.Last_Created); end if;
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
   end Create;
   overriding procedure Destroy (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      Trigger (Destroy_Failure);
      if Fault = Reentrant_Destroy then
         Fault := None;
         NAT.Core.Lifetime.Destroy (System.Null_Address);
      end if;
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
      Driver.Live.Delete (Handle);
      if Driver.Live.Is_Empty then
         Modal_Queue.Clear;
         Next_Result := Dialogs.Cancelled;
         Next_Path := Null_Unbounded_String;
      end if;
   end Destroy;
   overriding procedure Show (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
   end Show;
   overriding procedure Run (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      Show (Driver, Handle);
      if Queued /= No_Event then
         declare
            Event : constant Event_Id := Queued;
         begin
            Queued := No_Event;
            NAT.Core.Lifetime.Dispatch_Click (Event);
         end;
      end if;
   end Run;
   overriding procedure Set_Layout (Driver : in out Mock_Type; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural) is
      pragma Unreferenced (Mode, Padding, Spacing, Columns);
   begin
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
   end Set_Layout;
   procedure Ensure_Style (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
      if not Driver.Style_Values.Contains (Handle) then
         Driver.Style_Values.Insert (Handle, Style_Data'(others => <>));
      end if;
   end Ensure_Style;

   overriding procedure Set_Background (Driver : in out Mock_Type; Handle : Handle_Type; Color : Styles.Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Background := Color;
   end Set_Background;
   overriding procedure Set_Foreground (Driver : in out Mock_Type; Handle : Handle_Type; Color : Styles.Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Foreground := Color;
   end Set_Foreground;
   overriding procedure Set_Font_Size (Driver : in out Mock_Type; Handle : Handle_Type; Size : Positive) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Size := Size;
   end Set_Font_Size;
   overriding procedure Set_Font_Weight (Driver : in out Mock_Type; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Weight := Weight;
   end Set_Font_Weight;
   overriding procedure Set_Text (Driver : in out Mock_Type; Handle : Handle_Type; Text : String) is
   begin
      Driver.Text_Values.Replace (Handle, To_Unbounded_String (Text));
   end Set_Text;
   overriding function Get_Text (Driver : in out Mock_Type; Handle : Handle_Type) return String is
   begin
      return To_String (Driver.Text_Values.Element (Handle));
   end Get_Text;
   overriding procedure Set_Checked (Driver : in out Mock_Type; Handle : Handle_Type; Checked : Boolean) is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise GUI_Error; end if;
      if Checked then Driver.Checked_Values.Include (Handle);
      else Driver.Checked_Values.Exclude (Handle); end if;
   end Set_Checked;
   overriding function Is_Checked (Driver : in out Mock_Type; Handle : Handle_Type) return Boolean is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise GUI_Error; end if;
      return Driver.Checked_Values.Contains (Handle);
   end Is_Checked;
   overriding procedure Add_Item (Driver : in out Mock_Type; Handle : Handle_Type; Text : String) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise GUI_Error; end if;
      Driver.Selectors (Handle).Items.Append (To_Unbounded_String (Text));
   end Add_Item;
   overriding procedure Clear_Items (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise GUI_Error; end if;
      Driver.Selectors (Handle).Items.Clear;
      Driver.Selectors (Handle).Selected := 0;
   end Clear_Items;
   overriding procedure Set_Selected (Driver : in out Mock_Type; Handle : Handle_Type; Index : Natural) is
   begin
      if Driver.Tabs.Contains (Handle) then
         if Index = 0 or else Index > Natural (Driver.Tabs (Handle).Pages.Length) then
            raise GUI_Error with "Invalid tab index";
         end if;
         Driver.Tabs (Handle).Selected := Index;
         return;
      end if;
      if not Driver.Selectors.Contains (Handle) then raise GUI_Error; end if;
      if Index > Natural (Driver.Selectors (Handle).Items.Length) then
         raise GUI_Error with "Invalid selection index";
      end if;
      Driver.Selectors (Handle).Selected := Index;
   end Set_Selected;
   overriding function Get_Selected (Driver : in out Mock_Type; Handle : Handle_Type) return Natural is
   begin
      if Driver.Tabs.Contains (Handle) then
         return Driver.Tabs (Handle).Selected;
      end if;
      if not Driver.Selectors.Contains (Handle) then raise GUI_Error; end if;
      return Driver.Selectors (Handle).Selected;
   end Get_Selected;
   overriding procedure Table_Add_Column (Driver : in out Mock_Type; Handle : Handle_Type; Title : String; Width : Positive) is
      pragma Unreferenced (Title, Width);
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Columns := T.Columns + 1;
   end Table_Add_Column;
   overriding procedure Table_Set_Column_Width (Driver : in out Mock_Type; Handle : Handle_Type; Column, Width : Positive) is
      pragma Unreferenced (Driver, Handle, Column, Width);
   begin
      null;
   end Table_Set_Column_Width;
   overriding procedure Table_Add_Row (Driver : in out Mock_Type; Handle : Handle_Type; Cells : Tables.Cell_Array) is
      Row : Item_Lists.Vector;
   begin
      for Cell of Cells loop
         Row.Append (Cell);
      end loop;
      Driver.Tables_Data (Handle).Cells.Append (Row);
   end Table_Add_Row;
   overriding procedure Table_Remove_Row (Driver : in out Mock_Type; Handle : Handle_Type; Row : Positive) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Cells.Delete (Row);
      if T.Selected = Row then T.Selected := 0;
      elsif T.Selected > Row then T.Selected := T.Selected - 1; end if;
   end Table_Remove_Row;
   overriding procedure Table_Set_Cell (Driver : in out Mock_Type; Handle : Handle_Type; Row, Column : Positive; Text : String) is
   begin
      Driver.Tables_Data (Handle).Cells (Row).Replace_Element (Column, To_Unbounded_String (Text));
   end Table_Set_Cell;
   overriding function Table_Get_Cell (Driver : in out Mock_Type; Handle : Handle_Type; Row, Column : Positive) return String is
   begin
      return To_String (Driver.Tables_Data (Handle).Cells (Row).Element (Column));
   end Table_Get_Cell;
   overriding procedure Table_Clear (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      Driver.Tables_Data (Handle).Cells.Clear;
      Driver.Tables_Data (Handle).Selected := 0;
   end Table_Clear;
   overriding function Table_Row_Count (Driver : in out Mock_Type; Handle : Handle_Type) return Natural is
   begin
      return Natural (Driver.Tables_Data (Handle).Cells.Length);
   end Table_Row_Count;
   overriding function Table_Column_Count (Driver : in out Mock_Type; Handle : Handle_Type) return Natural is
   begin
      return Driver.Tables_Data (Handle).Columns;
   end Table_Column_Count;
   overriding procedure Table_Select_Row (Driver : in out Mock_Type; Handle : Handle_Type; Row : Natural) is
   begin
      Driver.Tables_Data (Handle).Selected := Row;
   end Table_Select_Row;
   overriding function Table_Selected_Row (Driver : in out Mock_Type; Handle : Handle_Type) return Natural is
   begin
      return Driver.Tables_Data (Handle).Selected;
   end Table_Selected_Row;
   overriding procedure Menu_Add_Separator (Driver : in out Mock_Type; Handle : Handle_Type) is
   begin
      -- A separator is not an independently addressable widget.
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
   end Menu_Add_Separator;
   overriding function Message_Dialog (Driver : in out Mock_Type; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean)
      return Dialogs.Dialog_Result_Type is
      pragma Unreferenced (Title, Text, Kind, Confirm);
      Result : constant Dialogs.Dialog_Result_Type := Next_Result;
   begin
      if not Driver.Live.Contains (Parent) then raise GUI_Error; end if;
      Next_Result := Dialogs.Cancelled;
      Dispatch_Modal_Queue;
      return Result;
   end Message_Dialog;

   overriding function File_Dialog (Driver : in out Mock_Type; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is
      pragma Unreferenced (Title, Default_Name, Mode);
      Result : constant String := To_String (Next_Path);
   begin
      if not Driver.Live.Contains (Parent) then raise GUI_Error; end if;
      Next_Path := Null_Unbounded_String;
      Dispatch_Modal_Queue;
      return Result;
   end File_Dialog;

   overriding procedure Dialog_Add_Button (Driver : in out Mock_Type; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type) is
      pragma Unreferenced (Text, Result);
   begin
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
   end Dialog_Add_Button;

   overriding function Show_Modal (Driver : in out Mock_Type; Handle : Handle_Type)
      return Dialogs.Dialog_Result_Type is
   begin
      if not Driver.Live.Contains (Handle) then raise GUI_Error; end if;
      Current_Modal := Handle;
      Modal_Result := Next_Result;
      Next_Result := Dialogs.Cancelled;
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
   end Show_Modal;

   overriding procedure End_Modal (Driver : in out Mock_Type; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type) is
   begin
      if not Driver.Live.Contains (Handle) or else Handle /= Current_Modal or else Modal_Ended then
         raise GUI_Error;
      end if;
      Modal_Result := Result;
      Modal_Ended := True;
   end End_Modal;

   Instance : aliased Mock_Type;
   function Last_Handle return Handle_Type is (Instance.Last_Created);
   function Last_Event return Event_Id is (Instance.Event);
   function Last_Activation return Event_Id is (Instance.Activation);
   procedure Reuse_Next_Handle (Handle : Handle_Type) is
   begin
      if Handle = No_Handle or else Instance.Live.Contains (Handle) then
         raise GUI_Error with "Invalid reusable handle";
      end if;
      Instance.Reuse := Handle;
   end Reuse_Next_Handle;
   procedure Click (Event : Event_Id) is
   begin
      NAT.Core.Lifetime.Dispatch_Click (Event);
   end Click;
   function Style_Of (Handle : Handle_Type) return Style_Data is
   begin
      if not Instance.Live.Contains (Handle) then raise GUI_Error; end if;
      if Instance.Style_Values.Contains (Handle) then
         return Instance.Style_Values.Element (Handle);
      end if;
      return (others => <>);
   end Style_Of;
   function Style_Count return Natural is (Natural (Instance.Style_Values.Length));
   function Live_Count return Natural is (Natural (Instance.Live.Length));
   function Driver return not null access Driver_Type'Class is (Instance'Access);
end NAT.Backend.Selected;
