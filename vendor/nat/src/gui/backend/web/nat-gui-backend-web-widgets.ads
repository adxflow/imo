with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

-- Backend-owned model. Only the original application task may mutate it.
-- HTML borrows a read-only view; the driver owns the single instance.
private package NAT.GUI.Backend.Web.Widgets is
   -- Implementation-local widget classification.
   type Kind_Type is
     (Application, Window, Panel, Button, Label, Text_Entry, Checkbox,
      Selector, Table, Menu_Bar, Menu, Menu_Item, Dialog, Tab_Bar, Tab);

   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;

   package Handles is new Ada.Containers.Ordered_Sets (Handle_Type);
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
   type Row_Data is record
      Values : Item_Lists.Vector;
      Background : Color_Type := (others => 0);
      Has_Background : Boolean := False;
   end record;
   package Rows is new Ada.Containers.Vectors (Positive, Row_Data);
   package Width_Lists is new Ada.Containers.Vectors (Positive, Positive);
   package Column_Events is new Ada.Containers.Vectors (Positive, Event_Id);
   type Table_Data is record
      Columns : Natural := 0;
      Titles : Item_Lists.Vector;
      Widths : Width_Lists.Vector;
      Events : Column_Events.Vector;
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
   type Dialog_Response is record
      Caption : Unbounded_String;
      Result : Dialog_Result_Type;
   end record;
   package Dialog_Responses is new Ada.Containers.Vectors (Positive, Dialog_Response);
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
      Responses : Dialog_Responses.Vector;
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

   function Create_Widget (Driver : in out Native_State; Kind : Kind_Type;
      Parent : Handle_Type; Text : String; Width, Height : Natural; Event, Activate_Event : Event_Id; Checked : Boolean := False; Expand : Boolean := True) return Object_Handle;

   procedure Object_Destroy (Driver : in out Native_State; Handle : Object_Handle);

   procedure Widget_Show (Driver : in out Native_State; Handle : Object_Handle);

   procedure Container_Set_Layout (Driver : in out Native_State; Handle : Object_Handle;
      Mode : Layout_Type; Padding, Spacing : Natural; Columns : Positive);

   procedure Widget_Set_Background (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type);

   procedure Widget_Set_Foreground (Driver : in out Native_State; Handle : Object_Handle; Color : Color_Type);

   procedure Widget_Set_Font_Size (Driver : in out Native_State; Handle : Object_Handle; Size : Positive);

   procedure Widget_Set_Font_Weight (Driver : in out Native_State; Handle : Object_Handle; Weight : Font_Weight_Type);

   procedure Label_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String);

   procedure Entry_Set_Text (Driver : in out Native_State; Handle : Object_Handle; Text : String);

   function Label_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String;

   function Entry_Get_Text (Driver : in out Native_State; Handle : Object_Handle) return String;

   procedure Checkbox_Set_Checked (Driver : in out Native_State; Handle : Object_Handle; Checked : Boolean);

   function Checkbox_Is_Checked (Driver : in out Native_State; Handle : Object_Handle) return Boolean;

   procedure Selector_Add_Item (Driver : in out Native_State; Handle : Object_Handle; Text : String);

   procedure Selector_Clear_Items (Driver : in out Native_State; Handle : Object_Handle);

   procedure Selector_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Item_Selection);

   procedure Tab_Bar_Set_Selected (Driver : in out Native_State; Handle : Object_Handle; Index : Tab_Index);

   function Selector_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Item_Selection;

   function Tab_Bar_Get_Selected (Driver : in out Native_State; Handle : Object_Handle) return Tab_Selection;

   procedure Table_Add_Column (Driver : in out Native_State; Handle : Object_Handle; Title : String; Width : Positive; Click_Event : Event_Id);

   procedure Table_Set_Column_Title (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Title : String);

   procedure Table_Set_Column_Width (Driver : in out Native_State; Handle : Object_Handle; Column : Column_Index; Width : Positive);

   procedure Table_Add_Row (Driver : in out Native_State; Handle : Object_Handle; Cells : Cell_Array);

   procedure Table_Set_Row_Background (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Color : Color_Type);

   procedure Table_Remove_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index);

   procedure Table_Set_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index; Text : String);

   function Table_Get_Cell (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Index; Column : Column_Index) return String;

   procedure Table_Clear_Rows (Driver : in out Native_State; Handle : Object_Handle);

   function Table_Row_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural;

   function Table_Column_Count (Driver : in out Native_State; Handle : Object_Handle) return Natural;

   procedure Table_Set_Selected_Row (Driver : in out Native_State; Handle : Object_Handle; Row : Row_Selection);

   function Table_Get_Selected_Row (Driver : in out Native_State; Handle : Object_Handle) return Row_Selection;

   procedure Menu_Add_Separator (Driver : in out Native_State; Handle : Object_Handle);

   function In_View
     (State : Native_State; H : Handle_Type; Scope : Handle_Type := No_Handle)
      return Boolean;
   function Has_Window (State : Native_State) return Boolean;
   function Img (Value : Natural) return String;
   function Img (Value : Handle_Type) return String;
end NAT.GUI.Backend.Web.Widgets;
