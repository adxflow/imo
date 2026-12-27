with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with NAT.Backend.Selected;
with NAT.Core.Session;
package body NAT.Core.Lifetime is
   use type System.Address;
   use type Ada.Containers.Count_Type;
   use type Backend.Kind_Type;
   use type Backend.Handle_Type;
   use type Backend.Event_Id;
   type State_Type is (Unbound, Alive, Destroying);
   type Node_Type is record
      Identity, Parent : System.Address;
      Dialog_Root : System.Address;
      Kind : Backend.Kind_Type;
      Handle : Backend.Handle_Type;
      State : State_Type;
      On_Click : Click_Handler;
      Event : Backend.Event_Id;
      On_Activate : Click_Handler;
      Activate_Event : Backend.Event_Id;
   end record;
   package Nodes is new Ada.Containers.Vectors (Positive, Node_Type);
   Tree : Nodes.Vector;
   Busy : Boolean := False;
   Dispatching : Boolean := False;
   Running : Boolean := False;
   Last_Event : Backend.Event_Id := Backend.No_Event;
   -- Modal state and the FIFO of events deferred until the outer callback returns.
   type Modal_State_Type is (Inactive, Standard, Custom, Closing);
   type Modal_Context_Type is record
      State       : Modal_State_Type := Inactive;
      Root        : System.Address := System.Null_Address;
      Dispatching : Boolean := False;
   end record;
   Modal : Modal_Context_Type;

   package Deferred_Events is new Ada.Containers.Vectors (Positive, Backend.Event_Id);
   Deferred : Deferred_Events.Vector;

   procedure Enter_Operation is
   begin
      if Busy then
         raise GUI_Error with "Reentrant lifecycle operation";
      end if;
      Busy := True;
   end Enter_Operation;

   function Find (Item : System.Address) return Natural is
   begin
      for I in 1 .. Natural (Tree.Length) loop
         if Tree (I).Identity = Item then return I; end if;
      end loop;
      return 0;
   end Find;

   function Require_Node (Item : System.Address) return Node_Type is
      I : Natural;
   begin
      Session.Check;
      if Busy then raise GUI_Error with "Lifecycle operation in progress"; end if;
      I := Find (Item);
      if I = 0 or else Tree (I).State /= Alive then
         raise GUI_Error with "Not alive";
      end if;
      return Tree (I);
   end Require_Node;

   function Is_Within (Item, Ancestor : System.Address) return Boolean is
      Current : System.Address := Item;
      I : Natural;
   begin
      while Current /= System.Null_Address loop
         if Current = Ancestor then return True; end if;
         I := Find (Current);
         if I = 0 then return False; end if;
         Current := Tree (I).Parent;
      end loop;
      return False;
   end Is_Within;

   function Event_In_Active_Dialog (Event : Backend.Event_Id) return Boolean is
   begin
      -- Closing still owns its queued native events until the backend returns.
      if Modal.State not in Custom | Closing or else Event = Backend.No_Event then
         return False;
      end if;
      for Node of Tree loop
         if Node.Event = Event or else Node.Activate_Event = Event then
            return Node.Dialog_Root = Modal.Root;
         end if;
      end loop;
      return False;
   end Event_In_Active_Dialog;

   procedure Check_Text (Text : String) is
   begin
      for Ch of Text loop
         if Ch = Character'Val (0) then raise GUI_Error with "NUL in text"; end if;
      end loop;
   end Check_Text;

   function Is_Alive (Item : System.Address) return Boolean is
      I : Natural;
   begin
      if not Session.Accessible then return False; end if;
      I := Find (Item);
      return I /= 0 and then Tree (I).State = Alive;
   end Is_Alive;
   procedure Create (Item, Parent : System.Address; Kind : Backend.Kind_Type;
                     Text : String := ""; Width, Height : Natural := 0;
                     On_Click : Click_Handler := null;
                     On_Activate : Click_Handler := null;
                     Expand : Boolean := True) is
      Parent_Handle : Backend.Handle_Type := Backend.No_Handle;
      Dialog_Root : System.Address := System.Null_Address;
      Handle : Backend.Handle_Type := Backend.No_Handle;
      Event, Activate_Event : Backend.Event_Id := Backend.No_Event;
      I : Natural;
      Claimed : Boolean := False;
      Entered : Boolean := False;
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      if Kind = Backend.Application then Session.Claim; Claimed := True;
      else Session.Check; end if;
      Enter_Operation;
      Entered := True;
      if Find (Item) /= 0 then raise GUI_Error with "Already bound"; end if;
      Check_Text (Text);
      if Kind /= Backend.Application then
         I := Find (Parent);
         if I = 0 or else Tree (I).State /= Alive then raise GUI_Error with "Parent not alive"; end if;
         if Kind = Backend.Tab then
            if Tree (I).Kind /= Backend.Tab_Bar then raise GUI_Error with "Invalid tab parent"; end if;
         elsif Tree (I).Kind = Backend.Tab_Bar then
            raise GUI_Error with "Tab bar accepts only tabs";
         elsif Kind = Backend.Dialog then
            if Tree (I).Kind /= Backend.Window then raise GUI_Error with "Invalid dialog parent"; end if;
         elsif Kind = Backend.Menu_Bar then
            if Tree (I).Kind /= Backend.Window then raise GUI_Error with "Invalid menu bar parent"; end if;
            for N of Tree loop
               if N.Parent = Parent and then N.Kind = Backend.Menu_Bar then
                  raise GUI_Error with "Window already has a menu bar";
               end if;
            end loop;
         elsif Kind = Backend.Menu or else Kind = Backend.Menu_Item then
            if (Kind = Backend.Menu and then Tree (I).Kind /= Backend.Menu_Bar)
              or else (Kind = Backend.Menu_Item and then Tree (I).Kind /= Backend.Menu) then
               raise GUI_Error with "Invalid menu parent";
            end if;
         end if;
         Parent_Handle := Tree (I).Handle;
         -- Ownership does not change while a widget is alive.
         Dialog_Root := (if Kind = Backend.Dialog then Item else Tree (I).Dialog_Root);
      end if;
      Tree.Reserve_Capacity (Tree.Length + 1);
      if On_Click /= null then
         if Last_Event = Backend.Event_Id'Last then
            raise GUI_Error with "Event identity exhausted";
         end if;
         Last_Event := Last_Event + 1;
         Event := Last_Event;
      end if;
      if On_Activate /= null then
         if Last_Event = Backend.Event_Id'Last then
            raise GUI_Error with "Event identity exhausted";
         end if;
         Last_Event := Last_Event + 1;
         Activate_Event := Last_Event;
      end if;
      Handle := D.Create (Kind, Parent_Handle, Text, Width, Height, Event, Activate_Event, Expand);
      if Handle = Backend.No_Handle then raise GUI_Error with "Backend returned no handle"; end if;
      Tree.Append (Node_Type'
        (Identity       => Item,
         Parent         => Parent,
         Dialog_Root    => Dialog_Root,
         Kind           => Kind,
         Handle         => Handle,
         State          => Alive,
         On_Click       => On_Click,
         Event          => Event,
         On_Activate    => On_Activate,
         Activate_Event => Activate_Event));
      Busy := False;
   exception
      when others =>
         begin
            if Handle /= Backend.No_Handle then D.Destroy (Handle); end if;
         exception
            when others =>
               if Entered then Busy := False; end if;
               if Claimed then Session.Release; end if;
               raise;
         end;
         if Entered then Busy := False; end if;
         if Claimed then Session.Release; end if;
         raise;
   end Create;
   procedure Destroy_Node (Item : System.Address) is
      I : Natural;
      N : Node_Type;
      Child : System.Address;
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      I := Find (Item);
      if I = 0 or else Tree (I).State = Destroying then return; end if;
      N := Tree (I);
      Tree (I).State := Destroying;
      loop
         Child := System.Null_Address;
         for J in 1 .. Natural (Tree.Length) loop
            if Tree (J).Parent = Item then Child := Tree (J).Identity; exit; end if;
         end loop;
         exit when Child = System.Null_Address;
         Destroy_Node (Child);
      end loop;
      D.Destroy (N.Handle);
      Tree.Delete (Find (Item));
   exception
      when others =>
         I := Find (Item);
         if I /= 0 then Tree (I).State := Alive; end if;
         raise;
   end Destroy_Node;

   procedure Destroy (Item : System.Address) is
      I : Natural;
      Is_Application : Boolean;
   begin
      if not Session.Accessible then return; end if;
      Enter_Operation;
      begin
         I := Find (Item);
         Is_Application := I /= 0 and then Tree (I).Kind = Backend.Application;
         if Modal.State /= Inactive and then Is_Within (Modal.Root, Item) then
            raise GUI_Error with "Cannot destroy active modal dialog or its owner";
         end if;
         if Is_Application and then (Running or Dispatching) then
            raise GUI_Error with "Cannot destroy active event session";
         end if;
         Destroy_Node (Item);
      exception
         when others => Busy := False; raise;
      end;
      Busy := False;
      if Is_Application then Deferred.Clear; Session.Release; end if;
   end Destroy;
   procedure Show (Item : System.Address) is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind = Backend.Dialog then
         raise GUI_Error with "Use Show_Modal for dialogs";
      end if;
      -- Menu visibility is controlled by the window and native menu bar.
      if N.Kind in Backend.Menu_Bar | Backend.Menu | Backend.Menu_Item then
         return;
      end if;
      Backend.Selected.Driver.Show (N.Handle);
   end Show;
   procedure Dispatch_One (Event : Backend.Event_Id) is
      Target, Dialog_Root : System.Address := System.Null_Address;
      Handler : Click_Handler := null;
      In_Modal : Boolean;

      procedure Set_Dispatching (Value : Boolean) is
      begin
         if In_Modal then
            Modal.Dispatching := Value;
         else
            Dispatching := Value;
         end if;
      end Set_Dispatching;
   begin
      if not Session.Accessible then return; end if;
      In_Modal := Modal.State /= Inactive;
      if Busy or else (not In_Modal and then Dispatching)
        or else Modal.Dispatching then
         raise GUI_Error with "Reentrant event dispatch";
      end if;
      if Event = Backend.No_Event then return; end if;
      for Node of Tree loop
         if Node.State = Alive then
            if Node.Event = Event and then Node.On_Click /= null
              and then (Node.Kind = Backend.Button
                        or else Node.Kind = Backend.Text_Entry
                        or else Node.Kind = Backend.Checkbox
                        or else Node.Kind = Backend.Selector
                        or else Node.Kind = Backend.Tab_Bar
                        or else Node.Kind = Backend.Table) then
               Handler := Node.On_Click;
            elsif (Node.Kind = Backend.Table or else Node.Kind = Backend.Menu_Item)
              and then Node.Activate_Event = Event
              and then Node.On_Activate /= null then
               Handler := Node.On_Activate;
            end if;
            if Handler /= null then
               Target := Node.Identity;
               Dialog_Root := Node.Dialog_Root;
               exit;
            end if;
         end if;
      end loop;
      if Handler = null then return; end if;
      -- Ordinary events run outside modals. Only the active custom dialog
      -- may dispatch child events; closing or inactive dialogs discard them.
      case Modal.State is
         when Inactive =>
            if Dialog_Root /= System.Null_Address then return; end if;
         when Standard | Custom | Closing =>
            if Dialog_Root = System.Null_Address then
               Deferred.Append (Event);
               return;
            end if;
            if Modal.State /= Custom or else Dialog_Root /= Modal.Root then
               return;
            end if;
      end case;

      Set_Dispatching (True);
      begin
         Handler (Target);
      exception
         when others => Set_Dispatching (False); raise;
      end;
      Set_Dispatching (False);
   end Dispatch_One;

   procedure Drain_Deferred is
      Position : Natural := 0;
      Event : Backend.Event_Id;
   begin
      -- A dispatched handler may open another modal and append events.
      -- Advance an index rather than shifting the vector or holding a cursor.
      while Position < Natural (Deferred.Length) loop
         Position := Position + 1;
         Event := Deferred.Element (Position);
         Dispatch_One (Event);
      end loop;
      Deferred.Clear;
   exception
      when others => Deferred.Clear; raise;
   end Drain_Deferred;

   procedure Dispatch_Click (Event : Backend.Event_Id) is
   begin
      if not Session.Accessible then return; end if;
      if Modal.State /= Inactive then
         Dispatch_One (Event);
      else
         if Busy or Dispatching then raise GUI_Error with "Reentrant event dispatch"; end if;
         Drain_Deferred;
         Dispatch_One (Event);
         Drain_Deferred;
      end if;
   exception
      when others =>
         if not Dispatching and then Modal.State = Inactive then Deferred.Clear; end if;
         raise;
   end Dispatch_Click;

   procedure Run (Item : System.Address) is
      -- Copy the node before entering the event loop: no active container
      -- reference may survive a call into application code.
      N : constant Node_Type := Require_Node (Item);
   begin
      if Running or else Dispatching or else Modal.State /= Inactive then
         raise GUI_Error with "Nested event loop";
      end if;
      Running := True;
      begin
         Drain_Deferred;
         Backend.Selected.Driver.Run (N.Handle);
      exception
         when others => Running := False; Deferred.Clear; raise;
      end;
      Running := False;
   end Run;
   procedure Set_Layout (Item : System.Address; Mode : Layout.Layout_Type;
      Padding, Spacing, Columns : Natural) is
      N : constant Node_Type := Require_Node (Item);
   begin
      for Child of Tree loop
         if Child.Parent = Item then raise GUI_Error with "Set layout before creating children"; end if;
      end loop;
      Backend.Selected.Driver.Set_Layout (N.Handle, Mode, Padding, Spacing, Columns);
   end Set_Layout;
   function Style_Handle (Item : System.Address) return Backend.Handle_Type is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind in Backend.Application | Backend.Menu_Bar | Backend.Menu | Backend.Menu_Item then
         raise GUI_Error with "Styles are not supported for this widget";
      end if;
      return N.Handle;
   end Style_Handle;

   procedure Set_Background (Item : System.Address; Color : Styles.Color_Type) is
      H : constant Backend.Handle_Type := Style_Handle (Item);
   begin
      Backend.Selected.Driver.Set_Background (H, Color);
   end Set_Background;
   procedure Set_Foreground (Item : System.Address; Color : Styles.Color_Type) is
      H : constant Backend.Handle_Type := Style_Handle (Item);
   begin
      Backend.Selected.Driver.Set_Foreground (H, Color);
   end Set_Foreground;
   procedure Set_Font_Size (Item : System.Address; Size : Positive) is
      H : constant Backend.Handle_Type := Style_Handle (Item);
   begin
      Backend.Selected.Driver.Set_Font_Size (H, Size);
   end Set_Font_Size;
   procedure Set_Font_Weight (Item : System.Address; Weight : Styles.Font_Weight_Type) is
      H : constant Backend.Handle_Type := Style_Handle (Item);
   begin
      Backend.Selected.Driver.Set_Font_Weight (H, Weight);
   end Set_Font_Weight;

   procedure Set_Native_Style (Item : System.Address; Rule : String) is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind in Backend.Application | Backend.Menu | Backend.Menu_Item then
         raise GUI_Error with "Styles are not supported for this widget";
      end if;
      Check_Text (Rule);
      Backend.Selected.Driver.Set_Native_Style (N.Handle, Rule);
   end Set_Native_Style;

   procedure Set_Left_Aligned (Item : System.Address) is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind not in Backend.Label | Backend.Button then
         raise GUI_Error with "Not a label or button";
      end if;
      Backend.Selected.Driver.Set_Left_Aligned (N.Handle);
   end Set_Left_Aligned;

   procedure Set_Minimum_Size (Item : System.Address; Width, Height : Natural) is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind in Backend.Application | Backend.Menu | Backend.Menu_Item then
         raise GUI_Error with "Size is not supported for this widget";
      end if;
      Backend.Selected.Driver.Set_Minimum_Size (N.Handle, Width, Height);
   end Set_Minimum_Size;

   function Text_Handle (Item : System.Address) return Backend.Handle_Type is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind not in Backend.Label | Backend.Text_Entry then
         raise GUI_Error with "Not a text widget";
      end if;
      return N.Handle;
   end Text_Handle;

   procedure Set_Text (Item : System.Address; Text : String) is
      H : constant Backend.Handle_Type := Text_Handle (Item);
   begin
      Check_Text (Text);
      Backend.Selected.Driver.Set_Text (H, Text);
   end Set_Text;

   function Get_Text (Item : System.Address) return String is
      H : constant Backend.Handle_Type := Text_Handle (Item);
   begin
      return Backend.Selected.Driver.Get_Text (H);
   end Get_Text;
   function Require_Handle (Item : System.Address; Kind : Backend.Kind_Type) return Backend.Handle_Type is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind /= Kind then raise GUI_Error with "Invalid widget kind"; end if;
      return N.Handle;
   end Require_Handle;

   procedure Begin_Update (Item : System.Address) is
   begin
      Backend.Selected.Driver.Begin_Update (Require_Handle (Item, Backend.Window));
   end Begin_Update;

   procedure End_Update (Item : System.Address) is
   begin
      Backend.Selected.Driver.End_Update (Require_Handle (Item, Backend.Window));
   end End_Update;

   procedure Set_Checked (Item : System.Address; Checked : Boolean) is
   begin
      Backend.Selected.Driver.Set_Checked (Require_Handle (Item, Backend.Checkbox), Checked);
   end Set_Checked;
   function Is_Checked (Item : System.Address) return Boolean is
   begin
      return Backend.Selected.Driver.Is_Checked (Require_Handle (Item, Backend.Checkbox));
   end Is_Checked;
   function Selector_Handle (Item : System.Address; Allow_Tabs : Boolean := False) return Backend.Handle_Type is
      N : constant Node_Type := Require_Node (Item);
   begin
      if N.Kind /= Backend.Selector
        and then not (Allow_Tabs and then N.Kind = Backend.Tab_Bar) then
         raise GUI_Error;
      end if;
      return N.Handle;
   end Selector_Handle;
   procedure Add_Item (Item : System.Address; Text : String) is
      H : constant Backend.Handle_Type := Selector_Handle (Item);
   begin
      Check_Text (Text);
      Backend.Selected.Driver.Add_Item (H, Text);
   end Add_Item;
   procedure Clear_Items (Item : System.Address) is
   begin
      Backend.Selected.Driver.Clear_Items (Selector_Handle (Item));
   end Clear_Items;
   procedure Set_Selected (Item : System.Address; Index : Natural) is
   begin
      Backend.Selected.Driver.Set_Selected (Selector_Handle (Item, Allow_Tabs => True), Index);
   end Set_Selected;
   function Get_Selected (Item : System.Address) return Natural is
   begin
      return Backend.Selected.Driver.Get_Selected (Selector_Handle (Item, Allow_Tabs => True));
   end Get_Selected;
   procedure Check_Column (Handle : Backend.Handle_Type; Column : Positive) is
   begin
      if Column > Backend.Selected.Driver.Table_Column_Count (Handle) then
         raise GUI_Error with "Invalid table column";
      end if;
   end Check_Column;

   procedure Check_Row (Handle : Backend.Handle_Type; Row : Natural) is
   begin
      if Row > Backend.Selected.Driver.Table_Row_Count (Handle) then
         raise GUI_Error with "Invalid table row";
      end if;
   end Check_Row;

   procedure Table_Add_Column (Item : System.Address; Title : String; Width : Positive) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      if D.Table_Row_Count (H) /= 0 then raise GUI_Error with "Table is not empty"; end if;
      Check_Text (Title);
      D.Table_Add_Column (H, Title, Width);
   end Table_Add_Column;

   procedure Table_Set_Column_Width (Item : System.Address; Column, Width : Positive) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Check_Column (H, Column);
      D.Table_Set_Column_Width (H, Column, Width);
   end Table_Set_Column_Width;

   procedure Table_Add_Row (Item : System.Address; Cells : Tables.Cell_Array) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      if Cells'Length = 0 or else Cells'Length /= D.Table_Column_Count (H) then
         raise GUI_Error with "Invalid cell count";
      end if;
      for Cell of Cells loop
         Check_Text (Ada.Strings.Unbounded.To_String (Cell));
      end loop;
      D.Table_Add_Row (H, Cells);
   end Table_Add_Row;

   procedure Table_Remove_Row (Item : System.Address; Row : Positive) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Check_Row (H, Row);
      D.Table_Remove_Row (H, Row);
   end Table_Remove_Row;

   procedure Table_Set_Cell (Item : System.Address; Row, Column : Positive; Text : String) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Check_Row (H, Row);
      Check_Column (H, Column);
      Check_Text (Text);
      D.Table_Set_Cell (H, Row, Column, Text);
   end Table_Set_Cell;

   function Table_Get_Cell (Item : System.Address; Row, Column : Positive) return String is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Check_Row (H, Row);
      Check_Column (H, Column);
      return D.Table_Get_Cell (H, Row, Column);
   end Table_Get_Cell;

   procedure Table_Clear (Item : System.Address) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      D.Table_Clear (H);
   end Table_Clear;

   function Table_Row_Count (Item : System.Address) return Natural is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      return D.Table_Row_Count (H);
   end Table_Row_Count;

   function Table_Column_Count (Item : System.Address) return Natural is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      return D.Table_Column_Count (H);
   end Table_Column_Count;

   procedure Table_Select_Row (Item : System.Address; Row : Natural) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Check_Row (H, Row);
      D.Table_Select_Row (H, Row);
   end Table_Select_Row;

   function Table_Selected_Row (Item : System.Address) return Natural is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Table);
      D : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      return D.Table_Selected_Row (H);
   end Table_Selected_Row;

   procedure Menu_Add_Separator (Item : System.Address) is
   begin
      Backend.Selected.Driver.Menu_Add_Separator (Require_Handle (Item, Backend.Menu));
   end Menu_Add_Separator;

   subtype Open_Modal_State is Modal_State_Type range Standard .. Custom;

   procedure Begin_Modal (Item : System.Address; State : Open_Modal_State) is
   begin
      if Modal.State /= Inactive then raise GUI_Error with "Nested modal dialog"; end if;
      Modal := (State => State, Root => Item, Dispatching => False);
   end Begin_Modal;

   procedure Finish_Modal is
   begin
      Modal := (others => <>);
   end Finish_Modal;

   function Message_Dialog (Parent : System.Address; Title, Text : String;
      Kind : Dialogs.Message_Kind_Type; Confirm : Boolean) return Dialogs.Dialog_Result_Type is
      H : constant Backend.Handle_Type := Require_Handle (Parent, Backend.Window);
   begin
      Check_Text (Title);
      Check_Text (Text);
      Begin_Modal (Parent, Standard);
      begin
         declare
            R : constant Dialogs.Dialog_Result_Type :=
              Backend.Selected.Driver.Message_Dialog (H, Title, Text, Kind, Confirm);
         begin
            Finish_Modal;
            return R;
         end;
      exception
         when others => Finish_Modal; raise;
      end;
   end Message_Dialog;

   function File_Dialog (Parent : System.Address; Title, Default_Name : String;
      Mode : Backend.File_Dialog_Mode) return String is
      H : constant Backend.Handle_Type := Require_Handle (Parent, Backend.Window);
   begin
      Check_Text (Title);
      Check_Text (Default_Name);
      Begin_Modal (Parent, Standard);
      begin
         declare
            R : constant String := Backend.Selected.Driver.File_Dialog (H, Title, Default_Name, Mode);
         begin
            Finish_Modal;
            return R;
         end;
      exception
         when others => Finish_Modal; raise;
      end;
   end File_Dialog;

   procedure Dialog_Add_Button (Item : System.Address; Text : String; Result : Dialogs.Dialog_Result_Type) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Dialog);
   begin
      if Modal.Root = Item then raise GUI_Error with "Cannot add active dialog response button"; end if;
      Check_Text (Text);
      Backend.Selected.Driver.Dialog_Add_Button (H, Text, Result);
   end Dialog_Add_Button;

   function Show_Modal (Item : System.Address) return Dialogs.Dialog_Result_Type is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Dialog);
   begin
      Begin_Modal (Item, Custom);
      begin
         declare
            R : constant Dialogs.Dialog_Result_Type := Backend.Selected.Driver.Show_Modal (H);
         begin
            Finish_Modal;
            return R;
         end;
      exception
         when others => Finish_Modal; raise;
      end;
   end Show_Modal;

   procedure End_Modal (Item : System.Address; Result : Dialogs.Dialog_Result_Type) is
      H : constant Backend.Handle_Type := Require_Handle (Item, Backend.Dialog);
   begin
      if Modal.State /= Custom or else Item /= Modal.Root then
         raise GUI_Error with "Dialog is not modal";
      end if;
      Backend.Selected.Driver.End_Modal (H, Result);
      Modal.State := Closing;
   end End_Modal;
end NAT.Core.Lifetime;
