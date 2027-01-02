with Ada.Streams;
with Ada.Strings.Unbounded;

-- Single, toolkit-independent contract for all NAT backend implementations.
-- The interfaces describe Ada objects and their behavior, never native
-- handles or toolkit-specific resources.
private package NAT.GUI.Backend is

   ------------------------------------------------------------------------
   -- Contract Rules
   ------------------------------------------------------------------------

   -- GUI calls: owner task on the main OS thread.
   -- Text: UTF-8 without embedded NUL.
   -- Native failures: Backend_Error with diagnostics.
   -- Preserve application callback exceptions.
   -- Factories return live objects; parents must be live in the same
   -- backend/session. Roll back acquired resources on failure.
   -- Naming: declaring interface prefix (Object_Operation); created-object
   -- prefix for factories; Dialog_ prefix for standard dialogs.

   Backend_Error : exception;

   ------------------------------------------------------------------------
   -- Common Types
   ------------------------------------------------------------------------

   type Layout_Type is (Vertical, Horizontal, Grid);

   type Color_Component is range 0 .. 255;
   type Color_Type is record
      Red, Green, Blue : Color_Component;
   end record;

   type Font_Weight_Type is (Normal, Bold);
   type Text_Alignment_Type is (Left, Center, Right);

   type Message_Kind_Type is (Information, Warning, Error);
   type Dialog_Result_Type is (Accepted, Cancelled);

   subtype Row_Index    is Positive;
   subtype Column_Index is Positive;
   subtype Item_Index   is Positive;
   subtype Tab_Index    is Positive;

   subtype Row_Selection  is Natural range 0 .. Row_Index'Last;
   subtype Item_Selection is Natural range 0 .. Item_Index'Last;
   subtype Tab_Selection  is Natural range 0 .. Tab_Index'Last;

   No_Row  : constant Row_Selection := 0;
   No_Item : constant Item_Selection := 0;
   No_Tab  : constant Tab_Selection := 0;

   type Cell_Array is array (Column_Index range <>) of
     Ada.Strings.Unbounded.Unbounded_String;

   ------------------------------------------------------------------------
   -- Events
   ------------------------------------------------------------------------

   -- Capture event identities by value, never reconstruct them from reused
   -- native resources. Creation, destruction and programmatic setters
   -- must not emit user events. Discard stale events of a closed modal
   -- before it can be reopened. Never let callback exceptions cross
   -- a foreign ABI.

   type Event_Id is range 0 .. Long_Long_Integer'Last;
   No_Event : constant Event_Id := 0;
   type Event_Handler is access procedure (Event : Event_Id);
   type Event_Query is access function (Event : Event_Id) return Boolean;

   ------------------------------------------------------------------------
   -- Driver
   ------------------------------------------------------------------------

   type Driver_Type is limited interface;

   -- Register library-lifetime callbacks before Application_Create.
   -- Emit delivers captured event identities. Belongs_To_Active_Dialog
   -- identifies pending events of the closing modal for cleanup.
   -- Registration acquires no native resources and emits no events.
   procedure Driver_Set_Event_Callbacks
     (Driver : in out Driver_Type;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is abstract;

   -- Driver factories are grouped with their respective object interfaces.
   -- The standard dialog operations are grouped at the end of this contract.

   ------------------------------------------------------------------------
   -- Object
   ------------------------------------------------------------------------

   type Object_Type is limited interface;

   -- Core owns the Ada objects and destroys children before their parent.
   -- Release native resources only; never free the Ada object here.
   -- Destruction is idempotent. A native failure before resource release
   -- leaves the object alive and retryable.
   procedure Object_Destroy
     (Item : in out Object_Type) is abstract;

   -- Safe after Object_Destroy; must not dispatch events.
   function Object_Is_Alive
     (Item : Object_Type)
      return Boolean is abstract;

   ------------------------------------------------------------------------
   -- Application
   ------------------------------------------------------------------------

   type Application_Type is limited interface and Object_Type;

   function Application_Create
     (Driver : in out Driver_Type)
      return Application_Type'Class is abstract;

   -- Run the GUI event loop until stopped or no ordinary windows remain
   -- visible. Closing an ordinary window hides it without destroying its
   -- children. Reject nested application loops and propagate captured
   -- callback exceptions.
   procedure Application_Run
     (Item : in out Application_Type) is abstract;

   -- Request exit from the active loop after the current callback.
   -- Preserve windows, visibility and all objects. Discard pending
   -- application callbacks for this run and cancel any modal within it.
   -- Repeated calls and calls outside Run are harmless. Run may be called
   -- again; no stop request survives its return.
   procedure Application_Stop
     (Item : in out Application_Type) is abstract;

   ------------------------------------------------------------------------
   -- Widget
   ------------------------------------------------------------------------

   type Widget_Type is limited interface and Object_Type;

   -- Widget dimensions and spacing use logical pixels.
   -- Font sizes use points. Native themes may limit requested styles.

   -- Show without blocking. Custom dialogs use Dialog_Run_Modal instead.
   procedure Widget_Show
     (Item : in out Widget_Type) is abstract;

   procedure Widget_Set_Background
     (Item : in out Widget_Type;
      Color : Color_Type) is abstract;

   procedure Widget_Set_Foreground
     (Item : in out Widget_Type;
      Color : Color_Type) is abstract;

   procedure Widget_Set_Font_Size
     (Item : in out Widget_Type;
      Size : Positive) is abstract;

   procedure Widget_Set_Font_Weight
     (Item : in out Widget_Type;
      Weight : Font_Weight_Type) is abstract;

   -- A zero width or height requests the native default for that dimension.
   procedure Widget_Set_Minimum_Size
     (Item : in out Widget_Type;
      Width, Height : Natural) is abstract;

   -- Request growth into available layout space on each axis. False keeps
   -- the preferred size on that axis; native minimums and shared grid cells
   -- still apply. Overrides creation defaults for content children only.
   -- Silent; may be changed after creation. Unset widgets retain defaults.
   procedure Widget_Set_Expansion
     (Item : in out Widget_Type;
      Horizontal, Vertical : Boolean) is abstract;

   ------------------------------------------------------------------------
   -- Container
   ------------------------------------------------------------------------

   type Container_Type is limited interface and Widget_Type;

   -- Set the content layout before adding content children.
   -- Grid children are placed row-wise. Columns is ignored by box layouts.
   -- Native menus and dialog response buttons are outside this layout.
   procedure Container_Set_Layout
     (Item : in out Container_Type;
      Mode : Layout_Type;
      Padding, Spacing : Natural;
      Columns : Positive) is abstract;

   ------------------------------------------------------------------------
   -- Window
   ------------------------------------------------------------------------

   type Window_Type is limited interface and Container_Type;

   function Window_Create
     (Driver : in out Driver_Type;
      Parent : in out Application_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Window_Type'Class is abstract;

   -- Optional redraw batching. Nested batches are permitted.
   -- Pair Begin_Update and End_Update even on error. Neither changes
   -- visibility nor emits events.
   procedure Window_Begin_Update
     (Item : in out Window_Type) is null;

   procedure Window_End_Update
     (Item : in out Window_Type) is null;

   ------------------------------------------------------------------------
   -- Panel
   ------------------------------------------------------------------------

   type Panel_Type is limited interface and Container_Type;

   -- Child container with its own layout.
   -- Expand controls growth along the parent box layout's axis.
   function Panel_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Expand : Boolean := True)
      return Panel_Type'Class is abstract;

   ------------------------------------------------------------------------
   -- Button
   ------------------------------------------------------------------------

   type Button_Type is limited interface and Widget_Type;

   function Button_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Text : String;
      Click_Event : Event_Id)
      return Button_Type'Class is abstract;

   -- Button text alignment is independent of the containing layout.
   procedure Button_Set_Text_Alignment
     (Item : in out Button_Type;
      Alignment : Text_Alignment_Type) is abstract;

   -- Complete PNG bytes; an empty array removes the icon. Decode synchronously
   -- and own the image after return. Invalid data raises Backend_Error without
   -- replacing the previous image. Text and events remain unchanged; the image
   -- contributes to the preferred size.
   procedure Button_Set_Icon
     (Item : in out Button_Type;
      Data : Ada.Streams.Stream_Element_Array) is abstract;

   ------------------------------------------------------------------------
   -- Label
   ------------------------------------------------------------------------

   type Label_Type is limited interface and Widget_Type;

   function Label_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Text : String)
      return Label_Type'Class is abstract;

   -- Plain text, with independent horizontal alignment.
   procedure Label_Set_Text
     (Item : in out Label_Type;
      Text : String) is abstract;

   function Label_Get_Text
     (Item : in out Label_Type)
      return String is abstract;

   procedure Label_Set_Text_Alignment
     (Item : in out Label_Type;
      Alignment : Text_Alignment_Type) is abstract;

   ------------------------------------------------------------------------
   -- Entry
   ------------------------------------------------------------------------

   type Entry_Type is limited interface and Widget_Type;

   function Entry_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Text : String;
      Change_Event : Event_Id)
      return Entry_Type'Class is abstract;

   -- Single-line text input. Programmatic changes do not emit user events.
   procedure Entry_Set_Text
     (Item : in out Entry_Type;
      Text : String) is abstract;

   function Entry_Get_Text
     (Item : in out Entry_Type)
      return String is abstract;

   ------------------------------------------------------------------------
   -- Checkbox
   ------------------------------------------------------------------------

   type Checkbox_Type is limited interface and Widget_Type;

   function Checkbox_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Text : String;
      Checked : Boolean;
      Change_Event : Event_Id)
      return Checkbox_Type'Class is abstract;

   -- Programmatic changes do not emit user events.
   procedure Checkbox_Set_Checked
     (Item : in out Checkbox_Type;
      Checked : Boolean) is abstract;

   function Checkbox_Is_Checked
     (Item : in out Checkbox_Type)
      return Boolean is abstract;

   ------------------------------------------------------------------------
   -- Selector
   ------------------------------------------------------------------------

   type Selector_Type is limited interface and Widget_Type;

   function Selector_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Selector_Type'Class is abstract;

   -- Items are kept in insertion order; a new selector is empty.
   -- Adding an item preserves the current selection.
   procedure Selector_Add_Item
     (Item : in out Selector_Type;
      Text : String) is abstract;

   -- Remove all items and clear selection.
   procedure Selector_Clear
     (Item : in out Selector_Type) is abstract;

   -- One-based selection; No_Item clears it. Invalid indices raise
   -- Backend_Error without changing state.
   procedure Selector_Set_Selected
     (Item : in out Selector_Type;
      Index : Item_Selection) is abstract;

   function Selector_Get_Selected
     (Item : in out Selector_Type)
      return Item_Selection is abstract;

   ------------------------------------------------------------------------
   -- Table
   ------------------------------------------------------------------------

   type Table_Type is limited interface and Widget_Type;

   function Table_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Select_Event, Activate_Event : Event_Id)
      return Table_Type'Class is abstract;

   -- The backend owns the cell data; a new table is empty.
   -- Row and column indices are one-based. Invalid indices and cell counts
   -- raise Backend_Error without changing state.

   -- Add a column only when there are no rows.
   procedure Table_Add_Column
     (Item : in out Table_Type;
      Title : String;
      Width : Positive;
      Click_Event : Event_Id := No_Event) is abstract;

   -- Change the display title, preserving rows, width, selection and event.
   procedure Table_Set_Column_Title
     (Item : in out Table_Type;
      Column : Column_Index;
      Title : String) is abstract;

   procedure Table_Set_Column_Width
     (Item : in out Table_Type;
      Column : Column_Index;
      Width : Positive) is abstract;

   -- Requires at least one column and exactly one cell per column.
   -- Cells are read in array order regardless of the lower bound.
   procedure Table_Add_Row
     (Item : in out Table_Type;
      Cells : Cell_Array) is abstract;

   -- Set one existing row's background silently. Newly added rows use the
   -- default table background. Removing/clearing rows discards their styling.
   procedure Table_Set_Row_Background
     (Item : in out Table_Type;
      Row : Row_Index;
      Color : Color_Type) is abstract;

   -- Preserve a surviving selection, or clear it if the selected row
   -- is removed. Remaining row indices follow their new positions.
   procedure Table_Remove_Row
     (Item : in out Table_Type;
      Row : Row_Index) is abstract;

   procedure Table_Set_Cell
     (Item : in out Table_Type;
      Row : Row_Index;
      Column : Column_Index;
      Text : String) is abstract;

   function Table_Get_Cell
     (Item : in out Table_Type;
      Row : Row_Index;
      Column : Column_Index)
      return String is abstract;

   -- Remove all rows and clear selection; preserve column definitions.
   procedure Table_Clear
     (Item : in out Table_Type) is abstract;

   function Table_Row_Count
     (Item : in out Table_Type)
      return Natural is abstract;

   function Table_Column_Count
     (Item : in out Table_Type)
      return Natural is abstract;

   -- Select a row by its position, or use No_Row to clear selection.
   procedure Table_Select_Row
     (Item : in out Table_Type;
      Row : Row_Selection) is abstract;

   function Table_Selected_Row
     (Item : in out Table_Type)
      return Row_Selection is abstract;

   ------------------------------------------------------------------------
   -- Menu Bar
   ------------------------------------------------------------------------

   type Menu_Bar_Type is limited interface and Object_Type;

   -- Each window may own one native menu bar. Menus are objects, not
   -- ordinary widgets. Their visibility follows the owning window.
   function Menu_Bar_Create
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class)
      return Menu_Bar_Type'Class is abstract;

   ------------------------------------------------------------------------
   -- Menu
   ------------------------------------------------------------------------

   type Menu_Type is limited interface and Object_Type;

   function Menu_Create
     (Driver : in out Driver_Type;
      Parent : in out Menu_Bar_Type'Class;
      Text : String)
      return Menu_Type'Class is abstract;

   -- Separators are owned by the menu, not independent objects.
   procedure Menu_Add_Separator
     (Item : in out Menu_Type) is abstract;

   ------------------------------------------------------------------------
   -- Menu Item
   ------------------------------------------------------------------------

   type Menu_Item_Type is limited interface and Object_Type;

   function Menu_Item_Create
     (Driver : in out Driver_Type;
      Parent : in out Menu_Type'Class;
      Text : String;
      Activate_Event : Event_Id)
      return Menu_Item_Type'Class is abstract;

   ------------------------------------------------------------------------
   -- Tab Bar
   ------------------------------------------------------------------------

   type Tab_Bar_Type is limited interface and Widget_Type;

   function Tab_Bar_Create
     (Driver : in out Driver_Type;
      Parent : in out Container_Type'Class;
      Change_Event : Event_Id)
      return Tab_Bar_Type'Class is abstract;

   -- Select the first tab when it is created. An empty bar has No_Tab.
   -- Removing a tab preserves a surviving selection, otherwise selects
   -- an adjacent tab (or No_Tab when empty).
   -- Selection is one-based and silent; invalid indices raise Backend_Error.
   procedure Tab_Bar_Set_Selected
     (Item : in out Tab_Bar_Type;
      Index : Tab_Index) is abstract;

   function Tab_Bar_Get_Selected
     (Item : in out Tab_Bar_Type)
      return Tab_Selection is abstract;

   ------------------------------------------------------------------------
   -- Tab
   ------------------------------------------------------------------------

   type Tab_Type is limited interface and Container_Type;

   function Tab_Create
     (Driver : in out Driver_Type;
      Parent : in out Tab_Bar_Type'Class;
      Text : String)
      return Tab_Type'Class is abstract;

   ------------------------------------------------------------------------
   -- Dialog
   ------------------------------------------------------------------------

   type Dialog_Type is limited interface and Container_Type;

   function Dialog_Create
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title : String;
      Width, Height : Positive)
      return Dialog_Type'Class is abstract;

   -- Add a native response button owned by the dialog, not a separate
   -- backend object. Response buttons are outside the content layout.
   procedure Dialog_Add_Response_Button
     (Item : in out Dialog_Type;
      Text : String;
      Result : Dialog_Result_Type) is abstract;

   -- Block until the active dialog returns a result. Only one modal may
   -- be active. Hide the dialog on return so that its objects can be reused.
   -- Closing the dialog returns Cancelled.
   function Dialog_Run_Modal
     (Item : in out Dialog_Type)
      return Dialog_Result_Type is abstract;

   -- End the currently active modal dialog with the given result.
   procedure Dialog_End_Modal
     (Item : in out Dialog_Type;
      Result : Dialog_Result_Type) is abstract;

   ------------------------------------------------------------------------
   -- Standard Dialogs
   ------------------------------------------------------------------------

   -- The driver opens temporary native modal dialogs with a live parent
   -- window in the same backend/session. Calls block until a response.
   -- Cancellation is a normal result (False or an empty path).
   -- File dialogs select paths; the backend neither opens nor writes files.

   procedure Dialog_Show_Message
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title, Text : String;
      Kind : Message_Kind_Type) is abstract;

   function Dialog_Confirm
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title, Text : String)
      return Boolean is abstract;

   -- Select an existing file.
   function Dialog_Select_File
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title : String)
      return String is abstract;

   -- Select a save path, confirming overwrite if the file exists.
   function Dialog_Select_Save_Path
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title, Default_Name : String)
      return String is abstract;

   function Dialog_Select_Directory
     (Driver : in out Driver_Type;
      Parent : in out Window_Type'Class;
      Title : String)
      return String is abstract;

end NAT.GUI.Backend;
