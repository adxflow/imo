with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Streams;
with NAT.GUI.Backend.Web.Widgets; use NAT.GUI.Backend.Web.Widgets;
with NAT.GUI.Backend.Web.HTML;
with Ada.Exceptions;
with Ada.Text_IO;
with NAT.Web.Requests;
with NAT.Web.Responses;
with NAT.Web.Server;

package body NAT.GUI.Backend.Web is
   use type NAT.Web.Method_Type;
   package Requests renames NAT.Web.Requests;
   package Responses renames NAT.Web.Responses;
   Emit_Event : Event_Handler := null;
   Running, Stop_Requested : Boolean := False;
   Notice : Unbounded_String;
   procedure Local_Driver_Set_Event_Callbacks
     (Driver : in out Native_State;
      Emit : not null Event_Handler;
      Belongs_To_Active_Dialog : not null Event_Query) is
      pragma Unreferenced (Driver, Belongs_To_Active_Dialog);
   begin
      Emit_Event := Emit;
   end Local_Driver_Set_Event_Callbacks;
   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle);
   procedure Local_Application_Stop (Driver : in out Native_State; Handle : Object_Handle) is
   begin
      if not Driver.Live.Contains (Handle) then
         raise Backend_Error with "Web: Application_Stop failed";
      end if;
      if Running then Stop_Requested := True; end if;
   end Local_Application_Stop;
   procedure Local_Dialog_Show_Message (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String; Kind : Message_Kind_Type) is
      pragma Unreferenced (Driver, Parent, Kind);
   begin
      Notice := To_Unbounded_String (Title & ": " & Text);
   end Local_Dialog_Show_Message;

   function Local_Dialog_Confirm (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String) return Boolean;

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
   begin
      Driver.Parents (Handle).Responses.Append
        (Dialog_Response'(Caption => To_Unbounded_String (Text), Result => Result));
   end Local_Dialog_Add_Response_Button;

   Active_Dialog : Handle_Type := No_Handle;
   Dialog_Finished : Boolean := False;
   Dialog_Result : Dialog_Result_Type := Cancelled;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle)
      return Dialog_Result_Type;

   procedure Local_Dialog_End_Modal (Driver : in out Native_State; Handle : Object_Handle;
      Result : Dialog_Result_Type) is
      pragma Unreferenced (Driver);
   begin
      if Active_Dialog /= Handle or else Dialog_Finished then
         raise Backend_Error with "Web: dialog is not active";
      end if;
      Dialog_Result := Result;
      Dialog_Finished := True;
   end Local_Dialog_End_Modal;

   Instance : aliased Native_State;
   Server : NAT.Web.Server.Server_Type;

   -- All HTML is generated from backend-owned controls, independent of application code.
   -- Only the owner task reads or updates this model.
   Revision : Natural := 0;
   package Pending_Events is new Ada.Containers.Vectors (Positive, Event_Id);

   function Render return String is
     (HTML.Render (Instance, Revision, To_String (Notice), Stop_Requested));

   procedure Reject
     (Response : in out Responses.Response_Type; Status : NAT.Web.Status_Type; Message : String) is
   begin
      Responses.Set_Status (Response, Status);
      Responses.Set_Content (Response, Message);
   end Reject;

   procedure Redirect (Response : in out Responses.Response_Type) is
   begin
      Responses.Set_Status (Response, 303);
      Responses.Set_Header (Response, "Location", "/");
   end Redirect;

   function Valid_Post
     (Request : Requests.Request_Type; Response : in out Responses.Response_Type)
      return Boolean is
   begin
      if Requests.Get_Header (Request, "Origin") = "" then
         Reject (Response, 403, "403 Forbidden");
         return False;
      end if;
      if Requests.Get_Content_Type (Request) /= "application/x-www-form-urlencoded" then
         Reject (Response, 415, "415 Unsupported Media Type");
         return False;
      end if;
      return True;
   end Valid_Post;

   function Local_Dialog_Confirm (Driver : in out Native_State; Parent : Object_Handle;
      Title, Text : String) return Boolean is
      Reply : Responses.Response_Type;
      Finished, Accepted : Boolean := False;

      function Continue return Boolean is
        (not Finished and then not Stop_Requested and then
         Driver.Live.Contains (Parent) and then Widgets.Has_Window (Driver));

      procedure Handle_Confirmation
        (Request : Requests.Request_Type; Response : in out Responses.Response_Type) is
         Target : constant String := Requests.Get_Target (Request);
      begin
         case Requests.Get_Method (Request) is
            when NAT.Web.GET =>
               if Target = "/" then
                  Responses.Set_Content
                    (Response, HTML.Render
                       (Driver, Revision, To_String (Notice),
                        Stop_Requested => False, Confirmation => True,
                        Dialog_Title => Title, Dialog_Text => Text));
               else
                  Reject (Response, 404, "404 Not Found");
               end if;
            when NAT.Web.POST =>
               if not Valid_Post (Request, Response) then return; end if;
               if Target = "/confirm" then
                  -- Only this dialog's explicit answer can resume the
                  -- suspended event handler. Never replay application events.
                  if Requests.Get_Parameter (Request, "revision") = Img (Revision) then
                     declare
                        Decision : constant String := Requests.Get_Parameter (Request, "decision");
                     begin
                        if Decision in "accept" | "cancel" then
                           Accepted := Decision = "accept";
                           Finished := True;
                        end if;
                     end;
                  end if;
               elsif Target /= "/event" then
                  Reject (Response, 404, "404 Not Found");
                  return;
               end if;
               -- Old application and confirmation forms return to the
               -- current dialog without dispatching or changing its result.
               Redirect (Response);
            when others =>
               Responses.Set_Header (Response, "Allow", "GET, POST");
               Reject (Response, 405, "405 Method Not Allowed");
         end case;
      end Handle_Confirmation;
   begin
      if not Running then
         -- No browser can answer a confirmation before the server runs.
         Notice := To_Unbounded_String ("Confirmation requires a running browser session; cancelled.");
         return False;
      end if;
      Revision := Revision + 1;
      Redirect (Reply);
      NAT.Web.Server.Run_Nested
        (Server, Reply, Handle_Confirmation'Access, Continue'Access);
      Revision := Revision + 1;
      return Finished and Accepted and not Stop_Requested;
   exception
      when E : NAT.Web.Server_Error =>
         raise Backend_Error with Ada.Exceptions.Exception_Message (E);
   end Local_Dialog_Confirm;

   type Input_Update is record
      Handle : Object_Handle;
      Value : Unbounded_String;
      Index : Natural := 0;
      Checked : Boolean := False;
   end record;
   package Updates is new Ada.Containers.Vectors (Positive, Input_Update);

   procedure Process_Event
     (Request : Requests.Request_Type; Scope : Handle_Type := No_Handle;
      Response_Only : Boolean := False) is
      Target : Handle_Type := No_Handle;
      Row, Column : Natural := 0;
      Changes : Updates.Vector;
      Events : Pending_Events.Vector;
      Action : Event_Id := No_Event;
      Parameter : Unbounded_String := To_Unbounded_String ("revision");

      procedure Queue (Id : Event_Id) is
      begin
         if Id /= No_Event then Events.Append (Id); end if;
      end Queue;
   begin
      -- A stale browser form must not select a different row after refresh.
      -- Validate all submitted control values before mutating any widget.
      begin
         if Natural'Value (Requests.Get_Parameter (Request, "revision")) /= Revision then
            Notice := To_Unbounded_String ("Previous view expired. No action was performed; current view restored.");
            return;
         end if;
         if not Response_Only then
            Parameter := To_Unbounded_String ("event_target");
            Target := Handle_Type'Value (Requests.Get_Parameter (Request, "event_target"));
            Parameter := To_Unbounded_String ("event_row");
            Row := Natural'Value (Requests.Get_Parameter (Request, "event_row"));
            Parameter := To_Unbounded_String ("event_column");
            declare
               Value : constant String := Requests.Get_Parameter (Request, "event_column");
            begin
               if Value /= "" then Column := Natural'Value (Value); end if;
            end;
            if Target = No_Handle then
               if Scope = No_Handle then Stop_Requested := True; end if;
               return;
            end if;
            if not Widgets.In_View (Instance, Target, Scope) then return; end if;
            declare
               N : constant Parent_Data := Instance.Parents.Element (Target);
            begin
               if Column /= 0 and then (N.Kind /= Table or else Row /= 0) then return; end if;
               case N.Kind is
                  when Table =>
                     if Column /= 0 then
                        if Column > Widgets.Table_Column_Count (Instance, Target) then return; end if;
                        Action := Instance.Tables_Data (Target).Events.Element (Column);
                        if Action = No_Event then return; end if;
                     else
                        if Row = 0 or else Row > Widgets.Table_Row_Count (Instance, Target) then return; end if;
                        Action := N.Event;
                     end if;
                  when Tab_Bar =>
                     if Row = 0 or else Row > Natural (Instance.Tabs.Element (Target).Pages.Length) then return; end if;
                     Action := N.Event;
                  when Button => Action := N.Event;
                  when Menu_Item => Action := N.Activation;
                  when Text_Entry | Selector | Checkbox => null; -- queued only when changed
                  when others => return;
               end case;
            end;
         end if;
         for C in Instance.Parents.Iterate loop
            declare
               H : constant Object_Handle := Parent_Maps.Key (C);
               N : constant Parent_Data := Parent_Maps.Element (C);
            begin
               if N.Kind in Text_Entry | Checkbox | Selector and then Widgets.In_View (Instance, H, Scope) then
                  Parameter := To_Unbounded_String ("v" & Img (H));
                  declare
                     Value : constant String := Requests.Get_Parameter (Request, "v" & Img (H));
                     U : Input_Update := (Handle => H, Value => To_Unbounded_String (Value), others => <>);
                  begin
                     case N.Kind is
                        when Text_Entry =>
                           for Ch of Value loop
                              if Ch = Character'Val (0) then
                                 raise Constraint_Error with "Text entry contains NUL";
                              end if;
                           end loop;
                        when Selector =>
                           if Value = "" and then
                             Instance.Selectors.Element (H).Items.Is_Empty
                           then
                              U.Index := 0;
                           else
                              U.Index := Natural'Value (Value);
                           end if;
                           if U.Index > Natural (Instance.Selectors.Element (H).Items.Length) then
                              raise Constraint_Error with "Selector index outside available choices";
                           end if;
                        when Checkbox =>
                           if Value /= "" and then Value /= "1" then
                              raise Constraint_Error with "Invalid checkbox value";
                           end if;
                           U.Checked := Value = "1";
                        when others => null;
                     end case;
                     Changes.Append (U);
                  end;
               end if;
            end;
         end loop;
      exception
         when E : Constraint_Error =>
            Notice := To_Unbounded_String
              ("Invalid browser request (" & To_String (Parameter) & "): " &
               Ada.Exceptions.Exception_Message (E));
            Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error,
              "Invalid browser request (" & To_String (Parameter) & "): " &
              Ada.Exceptions.Exception_Information (E));
            return;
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
                     Widgets.Selector_Set_Selected (Instance, H, U.Index);
                     Queue (N.Event);
                  end if;
               when Checkbox =>
                  if Instance.Checked_Values.Contains (H) /= U.Checked then
                     Widgets.Checkbox_Set_Checked (Instance, H, U.Checked);
                     Queue (N.Event);
                  end if;
               when others => null;
            end case;
         end;
      end loop;
      if not Response_Only then
         if Instance.Parents.Element (Target).Kind = Table then
            if Column = 0 then Widgets.Table_Set_Selected_Row (Instance, Target, Row); end if;
         elsif Instance.Parents.Element (Target).Kind = Tab_Bar then
            Widgets.Tab_Bar_Set_Selected (Instance, Target, Row);
         end if;
         Queue (Action);
      end if;
      Revision := Revision + 1;
      -- Never hold a map cursor/reference across a callback: a callback may
      -- destroy the current page or even close the window.
      for Id of Events loop
         exit when Stop_Requested or else
           (Scope /= No_Handle and then
            (Dialog_Finished or else not Instance.Live.Contains (Scope)));
         if Emit_Event /= null then Emit_Event.all (Id); end if;
      end loop;
   end Process_Event;

   function Local_Dialog_Run_Modal (Driver : in out Native_State; Handle : Object_Handle)
      return Dialog_Result_Type is
      Reply : Responses.Response_Type;

      function Continue return Boolean is
        (not Dialog_Finished and then not Stop_Requested and then
         Driver.Live.Contains (Handle) and then Widgets.Has_Window (Driver));

      procedure Handle_Dialog
        (Request : Requests.Request_Type; Response : in out Responses.Response_Type) is
         Target : constant String := Requests.Get_Target (Request);
      begin
         case Requests.Get_Method (Request) is
            when NAT.Web.GET =>
               if Target = "/" then
                  Responses.Set_Content
                    (Response, HTML.Render (Driver, Revision, To_String (Notice),
                       Stop_Requested => False, Custom_Dialog => Handle));
               else
                  Reject (Response, 404, "404 Not Found");
               end if;
            when NAT.Web.POST =>
               if not Valid_Post (Request, Response) then return; end if;
               if Target = "/dialog-event" then
                  Process_Event (Request, Scope => Handle);
               elsif Target = "/dialog-result" then
                  if Requests.Get_Parameter (Request, "revision") = Img (Revision) then
                     declare
                        Decision : constant String := Requests.Get_Parameter (Request, "decision");
                        Previous_Revision : constant Natural := Revision;
                        Can_Accept : Boolean := False;
                     begin
                        if Decision = "cancel" then
                           Dialog_Result := Cancelled;
                           Dialog_Finished := True;
                        elsif Decision = "accept" then
                           for B of Driver.Parents (Handle).Responses loop
                              if B.Result = Accepted then Can_Accept := True; exit; end if;
                           end loop;
                           if Can_Accept then
                              -- A response button must synchronize the modal's
                              -- input controls just like an ordinary button.
                              Process_Event (Request, Scope => Handle, Response_Only => True);
                              if Revision /= Previous_Revision and then Continue then
                                 Dialog_Result := Accepted;
                                 Dialog_Finished := True;
                              end if;
                           end if;
                        end if;
                     end;
                  end if;
               elsif Target /= "/event" and then Target /= "/confirm" then
                  Reject (Response, 404, "404 Not Found");
                  return;
               end if;
               -- A background application event cannot reach the modal.
               Redirect (Response);
            when others =>
               Responses.Set_Header (Response, "Allow", "GET, POST");
               Reject (Response, 405, "405 Method Not Allowed");
         end case;
      end Handle_Dialog;
   begin
      if not Running then
         Notice := To_Unbounded_String ("Custom dialog requires a running browser session; cancelled.");
         return Cancelled;
      end if;
      if Active_Dialog /= No_Handle then
         raise Backend_Error with "Nested modal dialog";
      end if;
      Active_Dialog := Handle;
      Dialog_Finished := False;
      Dialog_Result := Cancelled;
      Notice := Null_Unbounded_String;
      Revision := Revision + 1;
      Redirect (Reply);
      begin
         NAT.Web.Server.Run_Nested (Server, Reply, Handle_Dialog'Access, Continue'Access);
      exception
         when others =>
            Active_Dialog := No_Handle;
            Revision := Revision + 1;
            raise;
      end;
      Active_Dialog := No_Handle;
      Revision := Revision + 1;
      Notice := Null_Unbounded_String;
      return (if Dialog_Finished and then not Stop_Requested then Dialog_Result else Cancelled);
   exception
      when E : NAT.Web.Server_Error =>
         raise Backend_Error with Ada.Exceptions.Exception_Message (E);
   end Local_Dialog_Run_Modal;

   -- The public HTTP server is general-purpose; only the GUI handler
   -- interprets these routes, requires a browser Origin and dispatches events.
   procedure Handle_Request
     (Request : Requests.Request_Type; Response : in out Responses.Response_Type) is
      Method : constant NAT.Web.Method_Type := Requests.Get_Method (Request);
      Target : constant String := Requests.Get_Target (Request);

   begin
      if Method = NAT.Web.GET then
         if Target /= "/" then Reject (Response, 404, "404 Not Found"); return; end if;
         Responses.Set_Content (Response, Render);
      elsif Method = NAT.Web.POST then
         if not Valid_Post (Request, Response) then return; end if;
         if Target /= "/event" then Reject (Response, 404, "404 Not Found"); return; end if;
         Process_Event (Request);
         if Stop_Requested or else not Widgets.Has_Window (Instance) then
            -- The server is about to stop, so no follow-up GET is possible.
            Responses.Set_Content (Response, Render);
         else
            -- Refreshing the resulting GET must not resend a previous event.
            Redirect (Response);
         end if;
      else
         Responses.Set_Header (Response, "Allow", "GET, POST");
         Reject (Response, 405, "405 Method Not Allowed");
         return;
      end if;
   end Handle_Request;

   procedure Local_Application_Run (Driver : in out Native_State; Handle : Object_Handle) is
      function Continue return Boolean is (Widgets.Has_Window (Instance) and then not Stop_Requested);
   begin
      if not Driver.Live.Contains (Handle) then raise Backend_Error with "Web application is not alive"; end if;
      Running := True;
      Stop_Requested := False;
      Notice := Null_Unbounded_String;
      if Continue then
         NAT.Web.Server.Run (Server, Handler => Handle_Request'Access, Continue => Continue'Access);
      end if;
      Running := False;
      Stop_Requested := False;
   exception
      when E : NAT.Web.Server_Error =>
         Running := False;
         Stop_Requested := False;
         raise Backend_Error with Ada.Exceptions.Exception_Message (E);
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
         Widgets.Object_Destroy (Instance, Item.Handle);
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
      Widgets.Widget_Show (Instance, H);
   end Widget_Show;

   overriding procedure Widget_Set_Background
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Widget_Set_Background (Instance, H, Color);
   end Widget_Set_Background;

   overriding procedure Widget_Set_Foreground
     (Item : in out Native_Widget;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Widget_Set_Foreground (Instance, H, Color);
   end Widget_Set_Foreground;

   overriding procedure Widget_Set_Font_Size
     (Item : in out Native_Widget;
      Size : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Widget_Set_Font_Size (Instance, H, Size);
   end Widget_Set_Font_Size;

   overriding procedure Widget_Set_Font_Weight
     (Item : in out Native_Widget;
      Weight : Font_Weight_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Widget_Set_Font_Weight (Instance, H, Weight);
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
      Widgets.Container_Set_Layout (Instance, H, Mode, Padding, Spacing, Columns);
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
   overriding procedure Button_Set_Icon
     (Item : in out Native_Button;
      Data : Ada.Streams.Stream_Element_Array) is
   begin
      if not Object_Is_Alive (Item) then raise Backend_Error with "Object is not alive"; end if;
      Instance.Parents (Item.Handle).Icon := To_Unbounded_String (HTML.Encode_Icon (Data));
   end Button_Set_Icon;

   overriding procedure Label_Set_Text
     (Item : in out Native_Label;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Widgets.Label_Set_Text (Instance, H, Text);
   end Label_Set_Text;

   overriding function Label_Get_Text
     (Item : in out Native_Label)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Label_Get_Text (Instance, H);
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
      Widgets.Entry_Set_Text (Instance, H, Text);
   end Entry_Set_Text;

   overriding function Entry_Get_Text
     (Item : in out Native_Entry)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Entry_Get_Text (Instance, H);
   end Entry_Get_Text;

   overriding procedure Checkbox_Set_Checked
     (Item : in out Native_Checkbox;
      Checked : Boolean) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Checkbox_Set_Checked (Instance, H, Checked);
   end Checkbox_Set_Checked;

   overriding function Checkbox_Is_Checked
     (Item : in out Native_Checkbox)
      return Boolean is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Checkbox_Is_Checked (Instance, H);
   end Checkbox_Is_Checked;

   overriding procedure Selector_Add_Item
     (Item : in out Native_Selector;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      Widgets.Selector_Add_Item (Instance, H, Text);
   end Selector_Add_Item;

   overriding procedure Selector_Clear
     (Item : in out Native_Selector) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Selector_Clear_Items (Instance, H);
   end Selector_Clear;

   overriding procedure Selector_Set_Selected
     (Item : in out Native_Selector;
      Index : Item_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Selector_Set_Selected (Instance, H, Index);
   end Selector_Set_Selected;

   overriding function Selector_Get_Selected
     (Item : in out Native_Selector)
      return Item_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Selector_Get_Selected (Instance, H);
   end Selector_Get_Selected;

   overriding procedure Table_Add_Column
     (Item : in out Native_Table;
      Title : String;
      Width : Positive;
      Click_Event : Event_Id) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Widgets.Table_Row_Count (Instance, H) /= 0 then
         raise Backend_Error with "Table is not empty";
      end if;
      Widgets.Table_Add_Column (Instance, H, Title, Width, Click_Event);
   end Table_Add_Column;

   overriding procedure Table_Set_Column_Title
     (Item : in out Native_Table;
      Column : Column_Index;
      Title : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Title);
      if Column > Widgets.Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Widgets.Table_Set_Column_Title (Instance, H, Column, Title);
   end Table_Set_Column_Title;

   overriding procedure Table_Set_Column_Width
     (Item : in out Native_Table;
      Column : Column_Index;
      Width : Positive) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Widgets.Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      Widgets.Table_Set_Column_Width (Instance, H, Column, Width);
   end Table_Set_Column_Width;

   overriding procedure Table_Add_Row
     (Item : in out Native_Table;
      Cells : Cell_Array) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Cells'Length = 0 or else Cells'Length /= Widgets.Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid cell count";
      end if;
      for Cell of Cells loop
         Check_Text (Ada.Strings.Unbounded.To_String (Cell));
      end loop;
      Widgets.Table_Add_Row (Instance, H, Cells);
   end Table_Add_Row;

   overriding procedure Table_Set_Row_Background
     (Item : in out Native_Table;
      Row : Row_Index;
      Color : Color_Type) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Widgets.Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Widgets.Table_Set_Row_Background (Instance, H, Row, Color);
   end Table_Set_Row_Background;

   overriding procedure Table_Remove_Row
     (Item : in out Native_Table;
      Row : Row_Index) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Widgets.Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Widgets.Table_Remove_Row (Instance, H, Row);
   end Table_Remove_Row;

   overriding procedure Table_Set_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index;
      Text : String) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Check_Text (Text);
      if Column > Widgets.Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Widgets.Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Widgets.Table_Set_Cell (Instance, H, Row, Column, Text);
   end Table_Set_Cell;

   overriding function Table_Get_Cell
     (Item : in out Native_Table;
      Row : Row_Index;
      Column : Column_Index)
      return String is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Column > Widgets.Table_Column_Count (Instance, H) then
         raise Backend_Error with "Invalid table column";
      end if;
      if Row > Widgets.Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      return Widgets.Table_Get_Cell (Instance, H, Row, Column);
   end Table_Get_Cell;

   overriding procedure Table_Clear
     (Item : in out Native_Table) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Table_Clear_Rows (Instance, H);
   end Table_Clear;

   overriding function Table_Row_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Table_Row_Count (Instance, H);
   end Table_Row_Count;

   overriding function Table_Column_Count
     (Item : in out Native_Table)
      return Natural is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Table_Column_Count (Instance, H);
   end Table_Column_Count;

   overriding procedure Table_Select_Row
     (Item : in out Native_Table;
      Row : Row_Selection) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      if Row > Widgets.Table_Row_Count (Instance, H) then
         raise Backend_Error with "Invalid table row";
      end if;
      Widgets.Table_Set_Selected_Row (Instance, H, Row);
   end Table_Select_Row;

   overriding function Table_Selected_Row
     (Item : in out Native_Table)
      return Row_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Table_Get_Selected_Row (Instance, H);
   end Table_Selected_Row;

   overriding procedure Menu_Add_Separator
     (Item : in out Native_Menu) is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      Widgets.Menu_Add_Separator (Instance, H);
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
      Widgets.Tab_Bar_Set_Selected (Instance, H, Index);
   end Tab_Bar_Set_Selected;

   overriding function Tab_Bar_Get_Selected
     (Item : in out Native_Tab_Bar)
      return Tab_Selection is
      H : constant Object_Handle := Live_Handle (Item);
   begin
      return Widgets.Tab_Bar_Get_Selected (Instance, H);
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
         Item.Handle := Widgets.Create_Widget (Instance, Application, No_Handle, "", 0, 0, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Window, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Panel, Live_Handle (Parent), "", 0, 0, No_Event, No_Event, Expand => Expand);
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
         Item.Handle := Widgets.Create_Widget (Instance, Button, Live_Handle (Parent), Text, 0, 0, Click_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Label, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Text_Entry, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Checkbox, Live_Handle (Parent), Text, 0, 0, Change_Event, No_Event, Checked => Checked);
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
         Item.Handle := Widgets.Create_Widget (Instance, Selector, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Table, Live_Handle (Parent), "", 0, 0, Select_Event, Activate_Event);
      end return;
   end Table_Create;

   overriding function Menu_Bar_Create
     (Driver : in out Concrete_Driver;
      Parent : in out Window_Type'Class)
      return Menu_Bar_Type'Class is
      pragma Unreferenced (Driver);
   begin
      return Item : Native_Menu_Bar do
         Item.Handle := Widgets.Create_Widget (Instance, Menu_Bar, Live_Handle (Parent), "", 0, 0, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Menu, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Menu_Item, Live_Handle (Parent), Text, 0, 0, No_Event, Activate_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Dialog, Live_Handle (Parent), Title, Width, Height, No_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Tab_Bar, Live_Handle (Parent), "", 0, 0, Change_Event, No_Event);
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
         Item.Handle := Widgets.Create_Widget (Instance, Tab, Live_Handle (Parent), Text, 0, 0, No_Event, No_Event);
      end return;
   end Tab_Create;

   Selected_Driver : aliased Concrete_Driver;
   function Driver return not null access Driver_Type'Class is
     (Selected_Driver'Access);

end NAT.GUI.Backend.Web;
