with Ada.Strings.Fixed;

package body NAT.GUI.Backend.Web.Widgets is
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

   procedure Object_Destroy (Driver : in out Native_State; Handle : Object_Handle) is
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
   end Object_Destroy;
   procedure Widget_Show (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Widget_Show failed"; end if;
      Driver.Parents (Handle).Visible := True;
   end Widget_Show;
   procedure Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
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
   end Container_Set_Layout;
   procedure Ensure_Style (Driver : in out Native_State; Handle : Handle_Type) is
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Ensure_Style failed"; end if;
      if not Driver.Style_Values.Contains (Handle) then
         Driver.Style_Values.Insert (Handle, Style_Data'(others => <>));
      end if;
   end Ensure_Style;

   procedure Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Background := Color;
      Driver.Style_Values (Handle).Has_Background := True;
   end Widget_Set_Background;
   procedure Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Foreground := Color;
      Driver.Style_Values (Handle).Has_Foreground := True;
   end Widget_Set_Foreground;
   procedure Widget_Set_Font_Size (Driver : in out Native_State; Handle : Object_Handle; Size : Positive) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Size := Size;
   end Widget_Set_Font_Size;
   procedure Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Object_Handle; Weight : Font_Weight_Type) is
   begin
      Ensure_Style (Driver, Handle);
      Driver.Style_Values (Handle).Font_Weight := Weight;
   end Widget_Set_Font_Weight;
   procedure Set_Widget_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Driver.Text_Values.Replace (Handle, To_Unbounded_String (Text));
   end Set_Widget_Text;
   procedure Label_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Set_Widget_Text (Driver, Handle, Text);
   end Label_Set_Text;
   procedure Entry_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      Set_Widget_Text (Driver, Handle, Text);
   end Entry_Set_Text;
   function Get_Widget_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
   begin
      return To_String (Driver.Text_Values.Element (Handle));
   end Get_Widget_Text;
   function Label_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   function Entry_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String is
     (Get_Widget_Text (Driver, Handle));
   procedure Checkbox_Set_Checked (Driver : in out Native_State; Handle : Object_Handle; Checked : Boolean) is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Web: Checkbox_Set_Checked failed"; end if;
      if Checked then Driver.Checked_Values.Include (Handle);
      else Driver.Checked_Values.Exclude (Handle); end if;
   end Checkbox_Set_Checked;
   function Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean is
   begin
      if not Driver.Checkboxes.Contains (Handle) then raise Backend_Error with "Web: Checkbox_Is_Checked failed"; end if;
      return Driver.Checked_Values.Contains (Handle);
   end Checkbox_Is_Checked;
   procedure Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Selector_Add_Item failed"; end if;
      Driver.Selectors (Handle).Items.Append (To_Unbounded_String (Text));
   end Selector_Add_Item;
   procedure Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Selector_Clear_Items failed"; end if;
      Driver.Selectors (Handle).Items.Clear;
      Driver.Selectors (Handle).Selected := 0;
   end Selector_Clear_Items;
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
   procedure Selector_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection) is
   begin
      Set_Widget_Selection (Driver, Handle, Index);
   end Selector_Set_Selected;
   procedure Tab_Bar_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Tab_Index) is
   begin
      Set_Widget_Selection (Driver, Handle, Index);
   end Tab_Bar_Set_Selected;
   function Get_Widget_Selection (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
   begin
      if Driver.Tabs.Contains (Handle) then
         return Driver.Tabs (Handle).Selected;
      end if;
      if not Driver.Selectors.Contains (Handle) then raise Backend_Error with "Web: Get_Selected failed"; end if;
      return Driver.Selectors (Handle).Selected;
   end Get_Widget_Selection;
   function Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection is
     (Get_Widget_Selection (Driver, Handle));
   function Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection is
     (Get_Widget_Selection (Driver, Handle));
   procedure Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive; Click_Event : Event_Id) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Columns := T.Columns + 1;
      T.Titles.Append (To_Unbounded_String (Title));
      T.Widths.Append (Width);
      T.Events.Append (Click_Event);
   end Table_Add_Column;
   procedure Table_Set_Column_Title (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Title : String) is
   begin
      Driver.Tables_Data (Handle).Titles.Replace_Element (Column, To_Unbounded_String (Title));
   end Table_Set_Column_Title;
   procedure Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive) is
   begin
      Driver.Tables_Data (Handle).Widths.Replace_Element (Column, Width);
   end Table_Set_Column_Width;
   procedure Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array) is
      Row : Row_Data;
   begin
      for Cell of Cells loop
         Row.Values.Append (Cell);
      end loop;
      Driver.Tables_Data (Handle).Cells.Append (Row);
   end Table_Add_Row;
   procedure Table_Set_Row_Background (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Color : Color_Type) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
      R : constant Rows.Reference_Type := T.Cells.Reference (Row);
   begin
      R.Background := Color;
      R.Has_Background := True;
   end Table_Set_Row_Background;
   procedure Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index) is
      T : constant Table_Values.Reference_Type := Driver.Tables_Data.Reference (Handle);
   begin
      T.Cells.Delete (Row);
      if T.Selected = Row then T.Selected := 0;
      elsif T.Selected > Row then T.Selected := T.Selected - 1; end if;
   end Table_Remove_Row;
   procedure Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String) is
   begin
      Driver.Tables_Data (Handle).Cells (Row).Values.Replace_Element (Column, To_Unbounded_String (Text));
   end Table_Set_Cell;
   function Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String is
      T : constant Table_Values.Constant_Reference_Type :=
        Driver.Tables_Data.Constant_Reference (Handle);
      R : constant Rows.Constant_Reference_Type :=
        Rows.Constant_Reference (T.Element.all.Cells, Row);
   begin
      return To_String (Item_Lists.Element (R.Values, Column));
   end Table_Get_Cell;
   procedure Table_Clear_Rows (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      Driver.Tables_Data (Handle).Cells.Clear;
      Driver.Tables_Data (Handle).Selected := 0;
   end Table_Clear_Rows;
   function Table_Row_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
   begin
      return Natural (Driver.Tables_Data (Handle).Cells.Length);
   end Table_Row_Count;
   function Table_Column_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural is
   begin
      return Driver.Tables_Data (Handle).Columns;
   end Table_Column_Count;
   procedure Table_Set_Selected_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Selection) is
   begin
      Driver.Tables_Data (Handle).Selected := Row;
   end Table_Set_Selected_Row;
   function Table_Get_Selected_Row (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection is
   begin
      return Driver.Tables_Data (Handle).Selected;
   end Table_Get_Selected_Row;
   procedure Menu_Add_Separator (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      -- A separator is not an independently addressable widget.
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web: Menu_Add_Separator failed"; end if;
   end Menu_Add_Separator;

   function Img (Value : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Both));
   function Img (Value : Handle_Type) return String is
     (Img (Natural (Value)));

   function In_View
     (State : Native_State; H : Handle_Type; Scope : Handle_Type := No_Handle)
      return Boolean is
      N : Parent_Data;
   begin
      if not State.Parents.Contains (H) then return False; end if;
      N := State.Parents.Element (H);
      -- Dialogs are always excluded from the application form. Their
      -- descendants belong only to the currently active modal form.
      if N.Kind = Dialog then return H = Scope; end if;
      if not N.Visible then return False; end if;
      if N.Kind = Tab then
         declare
            T : constant Tab_Data := State.Tabs.Element (N.Parent);
         begin
            if T.Selected = 0 or else T.Pages.Element (T.Selected) /= H then
               return False;
            end if;
         end;
      end if;
      return (if N.Parent = No_Handle then Scope = No_Handle
              else In_View (State, N.Parent, Scope));
   end In_View;

   function Has_Window (State : Native_State) return Boolean is
   begin
      for N of State.Parents loop
         if N.Kind = Window and then N.Visible then return True; end if;
      end loop;
      return False;
   end Has_Window;

end NAT.GUI.Backend.Web.Widgets;
