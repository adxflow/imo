with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Ada.Containers.Ordered_Sets;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Streams;
with EWS.HTTP;
with NAT.Backend.Web_HTTP;
package body NAT.Backend.Web is
   -- Implementation-local widget classification.
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);

   Emit_Event : Event_Handler := null;
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;

   package Handles is new Ada.Containers.Ordered_Sets (Handle_Type);
   Running, Stop_Requested : Boolean := False;
   Notice : Ada.Strings.Unbounded.Unbounded_String;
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
   -- Browser controls are represented on the application owner task.
   package Rows is new Ada.Containers.Vectors
     (Positive, Item_Lists.Vector, Item_Lists."=");
   package Width_Lists is new Ada.Containers.Vectors (Positive, Positive);
   type Table_Data is record
      Columns : Natural := 0;
      Titles : Item_Lists.Vector;
      Widths : Width_Lists.Vector;
      Cells : Rows.Vector;
      Selected : Natural := 0;
   end record;
   package Table_Values is new Ada.Containers.Ordered_Maps (Handle_Type, Table_Data);
   type Style_Data is record
      Background, Foreground : Color_Type := (others => 0);
      Has_Background, Has_Foreground : Boolean := False;
      Font_Size : Natural := 0;
      Font_Weight : Font_Weight_Type := Normal;
   end record;
   package Style_Maps is new Ada.Containers.Ordered_Maps (Handle_Type, Style_Data);
   type Parent_Data is record
      Parent : Handle_Type;
      Kind : Kind_Type;
      Event, Activation : Event_Id := No_Event;
      Caption, Icon : Unbounded_String;
      Width, Height : Natural := 0;
      Visible : Boolean := True;
      Mode : Layout_Type := Vertical;
      Padding, Spacing : Natural := 0;
      Columns : Positive := 2;
      Expand : Boolean := True;
      Expansion_Set, Expand_Horizontal, Expand_Vertical : Boolean := False;
      Alignment : Text_Alignment_Type := Center;
   end record;
   package Parent_Maps is new Ada.Containers.Ordered_Maps (Handle_Type, Parent_Data);
   type Native_State is record
      Parents : Parent_Maps.Map;
      Last : Handle_Type := 0;
      Last_Created : Handle_Type := 0;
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
      Added_Parent : Boolean := False;
   begin
      if Kind = Application then
         if not Driver.Live.Is_Empty then
            raise Backend_Error with "Application already exists";
         end if;
      elsif not Driver.Live.Contains (Parent) then
         raise Backend_Error with "Invalid web parent";
      end if;
      if Kind = Menu_Bar then
         for Child of Driver.Parents loop
            if Child.Parent = Parent and then Child.Kind = Menu_Bar then
               raise Backend_Error with "Window already has a menu bar";
            end if;
         end loop;
      end if;
      Driver.Last := Driver.Last + 1;
      Driver.Last_Created := Driver.Last;
      Driver.Live.Insert (Driver.Last_Created);
      begin
         Driver.Parents.Insert (Driver.Last_Created,
           (Parent => Parent, Kind => Kind, Caption => To_Unbounded_String (Text),
            Event => Event, Activation => Activate_Event, Width => Width, Height => Height,
            Expand => Expand, Visible => Kind /= Window and then Kind /= Dialog, others => <>));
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
      return Driver.Last_Created;
   exception
      when others =>
         if Added_Parent then Driver.Parents.Exclude (Driver.Last_Created); end if;
         raise;
   end Create_Widget;

   procedure Local_Object_Destroy (Driver : in out Native_State; Handle : Object_Handle) is
   begin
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
   end Local_Object_Destroy;
   procedure Local_Widget_Show (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Widget_Show failed"; end if;
      Driver.Parents (Handle).Visible := True;
   end Local_Widget_Show;
   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle);
   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then
         raise Backend_Error with "Web: Application_Stop failed";
      end if;
      if Running then Stop_Requested := True; end if;
   end Local_Application_Stop;
   procedure Local_Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
      Mode : Layout_Type; Padding, Spacing : Natural; Columns : Positive) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: invalid layout container"; end if;
      for Child of Driver.Parents loop
         if Child.Parent = Handle and then Child.Kind not in Menu_Bar | Dialog then
            raise Backend_Error with "Set layout before creating content children";
         end if;
      end loop;
      Driver.Parents (Handle).Mode := Mode;
      Driver.Parents (Handle).Padding := Padding;
      Driver.Parents (Handle).Spacing := Spacing;
      Driver.Parents (Handle).Columns := Columns;
   end Local_Container_Set_Layout;
   procedure Ensure_Style (Driver : in out Native_State; Handle : Handle_Type) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Ensure_Style failed"; end if;
      if not Driver.Style_Values.Contains (Handle) then
         Driver.Style_Values.Insert (Handle, Style_Data'(others => <>));
      end if;
   end Ensure_Style;

   procedure Local_Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Background := Color;
      Driver.Style_Values (Handle).Has_Background := True;
   end Local_Widget_Set_Background;
   procedure Local_Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Foreground := Color;
      Driver.Style_Values (Handle).Has_Foreground := True;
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
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Web: Checkbox_Set_Checked failed"; end if;
      if Checked then Driver.Checked_Values.Include (Handle);
      else Driver.Checked_Values.Exclude (Handle); end if;
   end Local_Checkbox_Set_Checked;
   function Local_Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Web: Checkbox_Is_Checked failed"; end if;
      return Driver.Checked_Values.Contains (Handle);
   end Local_Checkbox_Is_Checked;
   procedure Local_Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Selector_Add_Item failed"; end if;
      Driver.Selectors (Handle).Items.Append (To_Unbounded_String (Text));
   end Local_Selector_Add_Item;
   procedure Local_Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Selector_Clear_Items failed"; end if;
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
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Set_Selected failed"; end if;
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
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Get_Selected failed"; end if;
      return Driver.Selectors (Handle).Selected;
   end Get_Widget_Selection;
   function Local_Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Local_Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection is
     (Get_Widget_Selection (Driver, Handle));
   procedure Local_Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Columns := T.Columns + 1;
      T.Titles.Append (To_Unbounded_String (Title));
      T.Widths.Append (Width);
   end Local_Table_Add_Column;
   procedure Local_Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive) is
   begin
      Driver.Tables_Data (Handle).Widths.Replace_Element (Column, Width);
   end Local_Table_Set_Column_Width;
   procedure Local_Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array) is
      Row : Item_Lists.Vector;
   begin
      for Cell of Cells loop
         Row.Append (Cell);
      end loop;
      Driver.Tables_Data (Handle).Cells.Append (Row);
   end Local_Table_Add_Row;
   procedure Local_Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Cells.Delete (Row);
      if T.Selected = Row then T.Selected := 0;
      elsif T.Selected > Row then T.Selected := T.Selected - 1; end if;
   end Local_Table_Remove_Row;
   procedure Local_Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String) is
   begin
      Driver.Tables_Data (Handle).Cells (Row).Replace_Element (Column, To_Unbounded_String (Text));
   end Local_Table_Set_Cell;
   function Local_Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String is
      T : constant Table_Values.Constant_Reference_Type :=
        Driver.Tables_Data.Constant_Reference (Handle);
      R : constant Rows.Constant_Reference_Type :=
        Rows.Constant_Reference (T.Element.all.Cells, Row);
   begin
      return To_String (Item_Lists.Element (R.Element.all, Column));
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
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Menu_Add_Separator failed"; end if;
   end Local_Menu_Add_Separator;
   procedure Local_Dialog_Show_Message (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type) is
      pragma Unreferenced (Driver, Parent, Kind);
   begin
      Notice := To_Unbounded_String (Title & ": " & Text);
   end Local_Dialog_Show_Message;

   function Local_Dialog_Confirm (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String) return Boolean is
      pragma Unreferenced (Driver, Parent);
   begin
      Notice := To_Unbounded_String (Title & ": " & Text &
        " (Confirmation dialogs are not implemented in the Web experiment; cancelled.)");
      return False;
   end Local_Dialog_Confirm;

   function Local_Dialog_Select_File (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
      pragma Unreferenced (Driver, Parent, Title);
   begin
      Notice := To_Unbounded_String ("File dialogs are not implemented in the Web experiment.");
      return "";
   end Local_Dialog_Select_File;

   function Local_Dialog_Select_Save_Path (Driver : in out Native_State; Parent : Object_Handle;
      Title, Default_Name : String) return String is
      pragma Unreferenced (Default_Name);
   begin
      return Local_Dialog_Select_File (Driver, Parent, Title);
   end Local_Dialog_Select_Save_Path;

   function Local_Dialog_Select_Directory (Driver : in out Native_State; Parent : Object_Handle;
      Title : String) return String is
   begin
      return Local_Dialog_Select_File (Driver, Parent, Title);
   end Local_Dialog_Select_Directory;

   procedure Local_Dialog_Add_Response_Button (Driver : in out Native_State; Handle : Object_Handle;
      Text : String; Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver, Handle, Text, Result);
   begin
      null;
   end Local_Dialog_Add_Response_Button;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle)
      return Dialog_Result_Type is
      pragma Unreferenced (Driver, Handle);
   begin
      Notice := To_Unbounded_String ("Custom dialogs are not implemented in the Web experiment.");
      return Cancelled;
   end Local_Dialog_Run_Modal;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Object_Handle;
      Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver, Handle, Result);
   begin
      raise Backend_Error with "Custom dialogs are not implemented in the Web experiment";
   end Local_Dialog_End_Modal;

   Instance : aliased Native_State;

   -- All HTML is generated from backend-owned controls, never from IMO.
   -- Only the owner task reads or updates this model.
   Revision : Natural := 0;
   package Pending_Events is new Ada.Containers.Vectors (Positive, Event_Id);

   function Img (Value : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Both));
   function Img (Value : Handle_Type) return String is
     (Img (Natural (Value)));

   function Escape (Value : String) return String is
      Result : Unbounded_String;
   begin
      for C of Value loop
         case C is
            when '&' => Append (Result, "&amp;");
            when '<' => Append (Result, "&lt;");
            when '>' => Append (Result, "&gt;");
            when '"' => Append (Result, "&quot;");
            when ''' => Append (Result, "&#39;");
            when others => Append (Result, C);
         end case;
      end loop;
      return To_String (Result);
   end Escape;

   function CSS_Color (Color : Color_Type) return String is
     ("rgb(" & Img (Natural (Color.Red)) & "," & Img (Natural (Color.Green))
      & "," & Img (Natural (Color.Blue)) & ")");

   function In_View (H : Handle_Type) return Boolean is
      N : Parent_Data;
   begin
      if not Instance.Parents.Contains (H) then return False; end if;
      N := Instance.Parents.Element (H);
      if not N.Visible or else N.Kind = Dialog then return False; end if;
      if N.Kind = Tab then
         declare
            T : constant Tab_Data := Instance.Tabs.Element (N.Parent);
         begin
            if T.Selected = 0 or else T.Pages.Element (T.Selected) /= H then
               return False;
            end if;
         end;
      end if;
      return N.Parent = No_Handle or else In_View (N.Parent);
   end In_View;

   function Has_Window return Boolean is
   begin
      for N of Instance.Parents loop
         if N.Kind = Window and then N.Visible then return True; end if;
      end loop;
      return False;
   end Has_Window;

   function CSS (H : Handle_Type) return String is
      N : constant Parent_Data := Instance.Parents.Element (H);
      Result : Unbounded_String;
      Axis : constant Layout_Type :=
        (if N.Parent = No_Handle then Vertical else Instance.Parents.Element (N.Parent).Mode);
      Grow : constant Boolean :=
        (if N.Expansion_Set then
            (if Axis = Horizontal then N.Expand_Horizontal else N.Expand_Vertical)
         else N.Kind = Table or else (N.Kind = Panel and then N.Expand));
   begin
      Append (Result, (if Grow then "flex:1 1 0;" else "flex:0 0 auto;"));
      if N.Expansion_Set then
         if Axis = Horizontal then
            Append (Result, (if N.Expand_Vertical then "align-self:stretch;" else "align-self:flex-start;"));
         elsif Axis = Vertical then
            Append (Result, (if N.Expand_Horizontal then "align-self:stretch;" else "align-self:flex-start;"));
         end if;
      end if;
      if N.Kind /= Window then
         if N.Width > 0 then Append (Result, "min-width:" & Img (N.Width) & "px;"); end if;
         if N.Height > 0 then Append (Result, "min-height:" & Img (N.Height) & "px;"); end if;
      end if;
      if N.Kind in Window | Panel | Tab then
         if N.Mode = Grid then
            Append (Result, "display:grid;grid-template-columns:repeat(" & Img (N.Columns) &
              ",minmax(0,1fr));");
         else
            Append (Result, "display:flex;flex-direction:" &
              (if N.Mode = Horizontal then "row;" else "column;"));
         end if;
         Append (Result, "padding:" & Img (N.Padding) & "px;gap:" & Img (N.Spacing) & "px;");
      end if;
      if Instance.Style_Values.Contains (H) then
         declare
            S : constant Style_Data := Instance.Style_Values.Element (H);
         begin
            if S.Has_Background then Append (Result, "background:" & CSS_Color (S.Background) & ";"); end if;
            if S.Has_Foreground then Append (Result, "color:" & CSS_Color (S.Foreground) & ";"); end if;
            if S.Font_Size > 0 then Append (Result, "font-size:" & Img (S.Font_Size) & "pt;"); end if;
            if S.Font_Weight = Bold then Append (Result, "font-weight:700;"); end if;
         end;
      end if;
      if N.Kind in Label | Button then
         Append (Result, "text-align:" &
           (case N.Alignment is when Left => "left;", when Center => "center;", when Right => "right;"));
      end if;
      return To_String (Result);
   end CSS;

   function Render return String is
      HTML : Unbounded_String;
      procedure Add (Text : String) is
      begin
         Append (HTML, Text);
      end Add;

      procedure Node (H : Handle_Type);
      procedure Children (H : Handle_Type) is
      begin
         for C in Instance.Parents.Iterate loop
            if Parent_Maps.Element (C).Parent = H then Node (Parent_Maps.Key (C)); end if;
         end loop;
      end Children;

      procedure Node (H : Handle_Type) is
         N : constant Parent_Data := Instance.Parents.Element (H);
         Caption : constant String := Escape (To_String (N.Caption));
         Style : constant String := " style='" & CSS (H) & "'";
         Id : constant String := Img (H);
      begin
         if not In_View (H) then return; end if;
         case N.Kind is
            when Application => Children (H);
            when Window | Panel | Tab =>
               Add ("<section class='" & (if N.Kind = Window then "window" else "panel") & "'" & Style & ">");
               Children (H);
               Add ("</section>");
            when Label =>
               Add ("<div class='label'" & Style & ">" &
                 Escape (To_String (Instance.Text_Values.Element (H))) & "</div>");
            when Button | Menu_Item =>
               Add ("<button type='button'" & Style & " onclick='natSend(" & Id & ",0)'>");
               if Length (N.Icon) /= 0 then
                  Add ("<img alt='' width='20' height='20' style='vertical-align:middle;margin-right:6px' src='data:image/png;base64," &
                    To_String (N.Icon) & "'>");
               end if;
               Add (Caption & "</button>");
            when Text_Entry =>
               Add ("<input type='text' name='v" & Id & "'" & Style & " value='" &
                 Escape (To_String (Instance.Text_Values.Element (H))) &
                 "' onkeydown=""if(event.key==='Enter'){event.preventDefault();natSend(" & Id & ",0)}"">");
            when Checkbox =>
               Add ("<label" & Style & "><input type='checkbox' name='v" & Id & "' value='1'" &
                 (if Instance.Checked_Values.Contains (H) then " checked" else "") &
                 " onchange='natSend(" & Id & ",0)'> " & Caption & "</label>");
            when Selector =>
               declare
                  S : constant Selector_Data := Instance.Selectors.Element (H);
               begin
                  Add ("<select name='v" & Id & "'" & Style & " onchange='natSend(" & Id & ",0)'>");
                  Add ("<option value='0'" & (if S.Selected = 0 then " selected" else "") & "></option>");
                  for I in S.Items.First_Index .. S.Items.Last_Index loop
                     Add ("<option value='" & Img (I) & "'" &
                       (if I = S.Selected then " selected" else "") & ">" &
                       Escape (To_String (S.Items.Element (I))) & "</option>");
                  end loop;
                  Add ("</select>");
               end;
            when Table =>
               declare
                  T : constant Table_Data := Instance.Tables_Data.Element (H);
               begin
                  Add ("<div class='table-scroll'" & Style & "><table><thead><tr>");
                  for I in T.Titles.First_Index .. T.Titles.Last_Index loop
                     Add ("<th style='min-width:" & Img (T.Widths.Element (I)) & "px'>" &
                       Escape (To_String (T.Titles.Element (I))) & "</th>");
                  end loop;
                  Add ("</tr></thead><tbody>");
                  for I in T.Cells.First_Index .. T.Cells.Last_Index loop
                     Add ("<tr class='" & (if T.Selected = I then "selected" else "") &
                       "' tabindex='0' onclick='natSend(" & Id & "," & Img (I) & ")'" &
                       " onkeydown=""if(event.key==='Enter'){event.preventDefault();natSend(" & Id & "," & Img (I) & ")}"">");
                     for Value of T.Cells.Element (I) loop
                        Add ("<td>" & Escape (To_String (Value)) & "</td>");
                     end loop;
                     Add ("</tr>");
                  end loop;
                  Add ("</tbody></table></div>");
               end;
            when Menu_Bar =>
               Add ("<nav class='menu-bar'>");
               Children (H);
               Add ("</nav>");
            when Menu =>
               Add ("<details><summary>" & Caption & "</summary><div class='menu-items'>");
               Children (H);
               Add ("</div></details>");
            when Tab_Bar =>
               declare
                  T : constant Tab_Data := Instance.Tabs.Element (H);
               begin
                  Add ("<div" & Style & "><div class='tabs'>");
                  for I in T.Pages.First_Index .. T.Pages.Last_Index loop
                     Add ("<button type='button' onclick='natSend(" & Id & "," & Img (I) & ")' class='" &
                       (if T.Selected = I then "selected" else "") & "'>" &
                       Escape (To_String (Instance.Parents.Element (T.Pages.Element (I)).Caption)) &
                       "</button>");
                  end loop;
                  Add ("</div>");
                  Children (H);
                  Add ("</div>");
               end;
            when Dialog => null;
         end case;
      end Node;
   begin
      Add ("<!doctype html><html lang='de'><head><meta charset='utf-8'>" &
        "<meta name='viewport' content='width=device-width,initial-scale=1'>" &
        "<title>NAT Web</title><style>" &
        "*{box-sizing:border-box}body{margin:0;background:#eaeff2;color:#223448;font:14px system-ui,sans-serif}" &
        "form{margin:0}.window{min-height:100vh}.panel{min-width:0}.label{white-space:pre-wrap;overflow-wrap:anywhere}" &
        "button,input,select{font:inherit;color:inherit;border:1px solid #b7c1ca;border-radius:4px;padding:7px;background:#fff;min-width:0}" &
        "button,select,summary,tbody tr{cursor:pointer}button:hover,tr:hover{background:#e8f1f8}" &
        ".table-scroll{overflow:auto;min-width:0;min-height:100px;max-height:45vh;background:white}" &
        "table{width:100%;border-collapse:collapse;font-size:13px;text-align:left}" &
        "th,td{padding:7px 10px;border-bottom:1px solid #e6eaed;white-space:nowrap}th{position:sticky;top:0;background:#f1f4f6}" &
        ".selected{background:#dbeaf8}.menu-bar,.tabs{display:flex;gap:12px;padding:6px;flex-wrap:wrap;background:#f7f9fa}" &
        "details{position:relative}.menu-items{position:absolute;z-index:10;min-width:210px;background:white;padding:6px;box-shadow:0 4px 16px #bcc5cf}" &
        ".menu-items button{display:block;width:100%;text-align:left}.notice{padding:10px;background:#fff0d0}" &
        "</style><script>function natSend(h,r){let f=document.getElementById('nat');" &
        "f.elements.event_target.value=h;f.elements.event_row.value=r;f.submit()}</script></head><body>");
      if not Has_Window or else Stop_Requested then
         Add ("<p class='notice'>NAT Web session ended.</p></body></html>");
         return To_String (HTML);
      end if;
      Add ("<form id='nat' method='post' action='/event' onsubmit='return false'>" &
        "<input type='hidden' name='revision' value='" & Img (Revision) & "'>" &
        "<input type='hidden' name='event_target' value='0'><input type='hidden' name='event_row' value='0'>");
      if Length (Notice) /= 0 then Add ("<div class='notice'>" & Escape (To_String (Notice)) & "</div>"); end if;
      for C in Instance.Parents.Iterate loop
         if Parent_Maps.Element (C).Kind = Application then Node (Parent_Maps.Key (C)); end if;
      end loop;
      Add ("<button type='button' onclick='natSend(0,0)'>NAT Web beenden</button></form></body></html>");
      return To_String (HTML);
   end Render;

   type Input_Update is record
      Handle : Object_Handle;
      Value : Unbounded_String;
      Index : Natural := 0;
      Checked : Boolean := False;
   end record;
   package Updates is new Ada.Containers.Vectors (Positive, Input_Update);

   function Handle_Request (Request : EWS.HTTP.Request_P) return String is
      Target : Handle_Type := No_Handle;
      Row : Natural := 0;
      Changes : Updates.Vector;
      Events : Pending_Events.Vector;
      Action : Event_Id := No_Event;

      procedure Queue (Id : Event_Id) is
      begin
         if Id /= No_Event then Events.Append (Id); end if;
      end Queue;
   begin
      if EWS.HTTP.Get_Method (Request.all) /= "POST" then return Render; end if;
      -- A stale browser form must not select a different row after refresh.
      -- Validate all submitted control values before mutating any widget.
      begin
         if Natural'Value (Web_HTTP.Form_Value (Request.all, "revision")) /= Revision then
            Notice := To_Unbounded_String ("Previous view expired. Please try again.");
            return Render;
         end if;
         Target := Handle_Type'Value (Web_HTTP.Form_Value (Request.all, "event_target"));
         Row := Natural'Value (Web_HTTP.Form_Value (Request.all, "event_row"));
         if Target = No_Handle then
            Stop_Requested := True;
            return Render;
         end if;
         if not In_View (Target) then return Render; end if;
         declare
            N : constant Parent_Data := Instance.Parents.Element (Target);
         begin
            case N.Kind is
               when Table =>
                  if Row = 0 or else Row > Local_Table_Row_Count (Instance, Target) then return Render; end if;
                  Action := N.Event;
               when Tab_Bar =>
                  if Row = 0 or else Row > Natural (Instance.Tabs.Element (Target).Pages.Length) then return Render; end if;
                  Action := N.Event;
               when Button => Action := N.Event;
               when Menu_Item => Action := N.Activation;
               when Text_Entry | Selector | Checkbox => null; -- queued only when changed
               when others => return Render;
            end case;
         end;
         for C in Instance.Parents.Iterate loop
            declare
               H : constant Object_Handle := Parent_Maps.Key (C);
               N : constant Parent_Data := Parent_Maps.Element (C);
            begin
               if N.Kind in Text_Entry | Checkbox | Selector and then In_View (H) then
                  declare
                     Value : constant String := Web_HTTP.Form_Value (Request.all, "v" & Img (H));
                     U : Input_Update := (Handle => H, Value => To_Unbounded_String (Value), others => <>);
                  begin
                     case N.Kind is
                        when Text_Entry =>
                           for Ch of Value loop
                              if Ch = Character'Val (0) then raise Constraint_Error; end if;
                           end loop;
                        when Selector =>
                           U.Index := Natural'Value (Value);
                           if U.Index > Natural (Instance.Selectors.Element (H).Items.Length) then
                              raise Constraint_Error;
                           end if;
                        when Checkbox =>
                           if Value /= "" and then Value /= "1" then raise Constraint_Error; end if;
                           U.Checked := Value = "1";
                        when others => null;
                     end case;
                     Changes.Append (U);
                  end;
               end if;
            end;
         end loop;
      exception
         when Constraint_Error =>
            Notice := To_Unbounded_String ("Invalid browser request.");
            return Render;
      end;

      Notice := Null_Unbounded_String;
      for U of Changes loop
         declare
            H : constant Object_Handle := U.Handle;
            N : constant Parent_Data := Instance.Parents.Element (H);
         begin
            case N.Kind is
               when Text_Entry =>
                  if Instance.Text_Values.Element (H) /= U.Value then
                     Instance.Text_Values.Replace (H, U.Value);
                     Queue (N.Event);
                  end if;
               when Selector =>
                  if Instance.Selectors.Element (H).Selected /= U.Index then
                     Local_Selector_Set_Selected (Instance, H, U.Index);
                     Queue (N.Event);
                  end if;
               when Checkbox =>
                  if Instance.Checked_Values.Contains (H) /= U.Checked then
                     Local_Checkbox_Set_Checked (Instance, H, U.Checked);
                     Queue (N.Event);
                  end if;
               when others => null;
            end case;
         end;
      end loop;
      if Instance.Parents.Element (Target).Kind = Table then
         Local_Table_Set_Selected_Row (Instance, Target, Row);
      elsif Instance.Parents.Element (Target).Kind = Tab_Bar then
         Local_Tab_Bar_Set_Selected (Instance, Target, Row);
      end if;
      Queue (Action);
      Revision := Revision + 1;
      -- Never hold a map cursor/reference across a callback: a callback may
      -- destroy the current page or even close the window.
      for Id of Events loop
         exit when Stop_Requested;
         if Emit_Event /= null then Emit_Event.all (Id); end if;
      end loop;
      return Render;
   end Handle_Request;

   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle) is
      function Continue return Boolean is (Has_Window and then not Stop_Requested);
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web application is not alive"; end if;
      Running := True;
      Stop_Requested := False;
      Notice := Null_Unbounded_String;
      if Continue then NAT.Backend.Web_HTTP.Run (Handle_Request'Access, Continue'Access); end if;
      Running := False;
      Stop_Requested := False;
   exception
      when others =>
         Running := False;
         Stop_Requested := False;
         raise;
   end Local_Application_Run;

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
      Width : Positive);
   overriding procedure Table_Set_Column_Width
     (Item : in out Native_Table;
      Column : Column_Index;
      Width : Positive);
   overriding procedure Table_Add_Row
     (Item : in out Native_Table;
      Cells : Cell_Array);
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
      Instance.Parents (Item.Handle).Width := Width;
      Instance.Parents (Item.Handle).Height := Height;
   end Widget_Set_Minimum_Size;

   overriding procedure Widget_Set_Expansion
     (Item : in out Native_Widget;
      Horizontal, Vertical : Boolean) is
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Instance.Parents (Item.Handle).Expansion_Set := True;
      Instance.Parents (Item.Handle).Expand_Horizontal := Horizontal;
      Instance.Parents (Item.Handle).Expand_Vertical := Vertical;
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
      if Running then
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
      Instance.Parents (Item.Handle).Alignment := Alignment;
   end Button_Set_Text_Alignment;

   -- Validate PNG framing and checksums before publishing an image.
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
         raise Backend_Error with "Web: invalid PNG icon";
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

   function Base64 (Data : Ada.Streams.Stream_Element_Array) return String is
      Alphabet : constant String := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
      Result : Unbounded_String;
      Acc, Count : Natural := 0;
      procedure Output_Group is
         V : constant Natural := Acc * (256 ** (3 - Count));
      begin
         Append (Result, Alphabet (V / 2 ** 18 + 1));
         Append (Result, Alphabet ((V / 2 ** 12) mod 64 + 1));
         Append (Result, (if Count >= 2 then Alphabet ((V / 64) mod 64 + 1) else '='));
         Append (Result, (if Count = 3 then Alphabet (V mod 64 + 1) else '='));
         Acc := 0;
         Count := 0;
      end Output_Group;
   begin
      for B of Data loop
         Acc := Acc * 256 + Natural (B);
         Count := Count + 1;
         if Count = 3 then Output_Group; end if;
      end loop;
      if Count /= 0 then Output_Group; end if;
      return To_String (Result);
   end Base64;

   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array) is
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      if Data'Length /= 0 then Check_PNG (Data); end if;
      Instance.Parents (Item.Handle).Icon := To_Unbounded_String (Base64 (Data));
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
      Instance.Parents (Item.Handle).Alignment := Alignment;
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
      Width : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Local_Table_Row_Count (Instance, H) /= 0 then
         raise Backend_Error with "Table is not empty";
      end if;
      Local_Table_Add_Column (Instance, H, Title, Width);
   end Table_Add_Column;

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
      if Stop_Requested then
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
      if Stop_Requested then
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
      if Stop_Requested then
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
      if Stop_Requested then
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
      if Stop_Requested then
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
      if Stop_Requested then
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

end NAT.Backend.Web;
