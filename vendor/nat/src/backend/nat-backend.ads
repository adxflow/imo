with NAT.Layout;
with NAT.Styles;
with NAT.Tables;
with NAT.Dialogs;
private package NAT.Backend is
   -- Widget kinds and backend identities
   type Kind_Type is (Application, Window, Panel, Button, Label, Text_Entry, Checkbox, Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   type Event_Id is range 0 .. Long_Long_Integer'Last;
   No_Event : constant Event_Id := 0;

   -- Driver interface and lifecycle
   type Driver_Type is limited interface;
   -- Create failure must leave no acquired resource behind.
   -- Capture Event by value for each callback; never reconstruct it from a reused handle.
   -- Lifecycle operations must not dispatch application callbacks.
   function Create (Driver : in out Driver_Type; Kind : Kind_Type;
                    Parent : Handle_Type; Text : String;
                    Width, Height : Natural; Event, Activate_Event : Event_Id;
                    -- For Menu_Bar, this flag selects insertion at the top.
                    Expand : Boolean := True) return Handle_Type is abstract;
   -- On failure, the handle must remain valid and retryable.
   -- On success, the handle is invalidated exactly once.
   procedure Destroy (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;
   procedure Show (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;
   procedure Run (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;

   -- Optional redraw batching for a window; non-rendering/other drivers may ignore it.
   procedure Begin_Update (Driver : in out Driver_Type; Handle : Handle_Type) is null;
   procedure End_Update (Driver : in out Driver_Type; Handle : Handle_Type) is null;

   -- Layout
   procedure Set_Layout (Driver : in out Driver_Type; Handle : Handle_Type;
      Mode : Layout.Layout_Type; Padding, Spacing, Columns : Natural) is abstract;

   -- Styles: per-widget native appearance; font size is in points.
   -- Menu types are excluded by the core. Native themes may limit rendering.
   procedure Set_Background (Driver : in out Driver_Type; Handle : Handle_Type; Color : Styles.Color_Type) is abstract;
   procedure Set_Foreground (Driver : in out Driver_Type; Handle : Handle_Type; Color : Styles.Color_Type) is abstract;
   procedure Set_Font_Size (Driver : in out Driver_Type; Handle : Handle_Type; Size : Positive) is abstract;
   procedure Set_Font_Weight (Driver : in out Driver_Type; Handle : Handle_Type; Weight : Styles.Font_Weight_Type) is abstract;

   -- Optional native presentation extensions. Other drivers retain their defaults.
   procedure Set_Native_Style (Driver : in out Driver_Type; Handle : Handle_Type;
                              Rule : String) is null;
   procedure Set_Left_Aligned (Driver : in out Driver_Type; Handle : Handle_Type) is null;
   procedure Set_Minimum_Size (Driver : in out Driver_Type; Handle : Handle_Type;
                               Width, Height : Natural) is null;

   -- Labels and entries
   procedure Set_Text (Driver : in out Driver_Type; Handle : Handle_Type;
                       Text : String) is abstract;
   function Get_Text (Driver : in out Driver_Type; Handle : Handle_Type)
                      return String is abstract;

   -- Checkboxes
   procedure Set_Checked (Driver : in out Driver_Type; Handle : Handle_Type; Checked : Boolean) is abstract;
   function Is_Checked (Driver : in out Driver_Type; Handle : Handle_Type) return Boolean is abstract;

   -- Selectors
   -- Selector mutations are silent; index 0 means no selection.
   procedure Add_Item (Driver : in out Driver_Type; Handle : Handle_Type; Text : String) is abstract;
   procedure Clear_Items (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;
   procedure Set_Selected (Driver : in out Driver_Type; Handle : Handle_Type; Index : Natural) is abstract;
   function Get_Selected (Driver : in out Driver_Type; Handle : Handle_Type) return Natural is abstract;

   -- Tables
   -- Row and column indices start at 1; selection 0 means no row.
   -- All programmatic mutations are silent. Native widgets own their cells.
   procedure Table_Add_Column (Driver : in out Driver_Type; Handle : Handle_Type; Title : String; Width : Positive) is abstract;
   procedure Table_Set_Column_Width (Driver : in out Driver_Type; Handle : Handle_Type; Column, Width : Positive) is abstract;
   procedure Table_Add_Row (Driver : in out Driver_Type; Handle : Handle_Type; Cells : Tables.Cell_Array) is abstract;
   procedure Table_Remove_Row (Driver : in out Driver_Type; Handle : Handle_Type; Row : Positive) is abstract;
   procedure Table_Set_Cell (Driver : in out Driver_Type; Handle : Handle_Type; Row, Column : Positive; Text : String) is abstract;
   function Table_Get_Cell (Driver : in out Driver_Type; Handle : Handle_Type; Row, Column : Positive) return String is abstract;
   procedure Table_Clear (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;
   function Table_Row_Count (Driver : in out Driver_Type; Handle : Handle_Type) return Natural is abstract;
   function Table_Column_Count (Driver : in out Driver_Type; Handle : Handle_Type) return Natural is abstract;
   procedure Table_Select_Row (Driver : in out Driver_Type; Handle : Handle_Type; Row : Natural) is abstract;
   function Table_Selected_Row (Driver : in out Driver_Type; Handle : Handle_Type) return Natural is abstract;
   -- Menus
   procedure Menu_Add_Separator (Driver : in out Driver_Type; Handle : Handle_Type) is abstract;
   -- Dialogs: results use NAT's public enumeration, never native IDs.
   type File_Dialog_Mode is (Open_File, Save_File, Select_Directory);
   function Message_Dialog (Driver : in out Driver_Type; Parent : Handle_Type;
      Title, Text : String; Kind : Dialogs.Message_Kind_Type; Confirm : Boolean)
      return Dialogs.Dialog_Result_Type is abstract;
   function File_Dialog (Driver : in out Driver_Type; Parent : Handle_Type;
      Title, Default_Name : String; Mode : File_Dialog_Mode) return String is abstract;
   procedure Dialog_Add_Button (Driver : in out Driver_Type; Handle : Handle_Type;
      Text : String; Result : Dialogs.Dialog_Result_Type) is abstract;
   function Show_Modal (Driver : in out Driver_Type; Handle : Handle_Type)
      return Dialogs.Dialog_Result_Type is abstract;
   procedure End_Modal (Driver : in out Driver_Type; Handle : Handle_Type;
      Result : Dialogs.Dialog_Result_Type) is abstract;
end NAT.Backend;
