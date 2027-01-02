with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with NAT.GUI.Core.Session;

package body NAT.GUI.Core.Events is
   use type Backend.Event_Id;
   use type Objects.Handler_Type;

   type Registration is record
      Binding : Binding_Access;
      Target : Objects.Target_Access;
      Handler : Objects.Handler_Type := null;
      Indexed_Handler : Objects.Indexed_Handler_Type := null;
      Index : Positive := 1;
   end record;
   package Registry is new Ada.Containers.Ordered_Maps
     (Backend.Event_Id, Registration);
   Registrations : Registry.Map;
   Last_Event : Backend.Event_Id := Backend.No_Event;

   Running, Dispatching, Stop_Requested : Boolean := False;
   type Modal_State_Type is (Inactive, Standard_Modal, Custom_Modal, Closing);
   type Modal_Context_Type is record
      State : Modal_State_Type := Inactive;
      Root : Binding_Access := null;
      Dispatching : Boolean := False;
   end record;
   Modal : Modal_Context_Type;

   package Queues is new Ada.Containers.Vectors (Positive, Backend.Event_Id);
   Deferred : Queues.Vector;

   function Register
     (Binding : not null Binding_Access;
      Target : not null Objects.Target_Access;
      Handler : not null Objects.Handler_Type) return Backend.Event_Id is
   begin
      if Last_Event = Backend.Event_Id'Last then
         raise GUI_Error with "Event identity exhausted";
      end if;
      Last_Event := Last_Event + 1;
      Registrations.Insert (Last_Event, (Binding, Target, Handler, others => <>));
      return Last_Event;
   end Register;

   function Register_Indexed
     (Binding : not null Binding_Access;
      Target : not null Objects.Target_Access;
      Handler : not null Objects.Indexed_Handler_Type;
      Index : Positive) return Backend.Event_Id is
   begin
      if Last_Event = Backend.Event_Id'Last then
         raise GUI_Error with "Event identity exhausted";
      end if;
      Last_Event := Last_Event + 1;
      Registrations.Insert (Last_Event, (Binding, Target, null, Handler, Index));
      return Last_Event;
   end Register_Indexed;

   procedure Unregister (Event : Backend.Event_Id) is
   begin
      Registrations.Exclude (Event);
   end Unregister;

   procedure Unregister_All (Binding : Binding_Access) is
      Position : Registry.Cursor := Registrations.First;
      Next : Registry.Cursor;
   begin
      while Registry.Has_Element (Position) loop
         Next := Registry.Next (Position);
         if Registry.Element (Position).Binding = Binding then
            Registrations.Delete (Position);
         end if;
         Position := Next;
      end loop;
   end Unregister_All;

   function Belongs_To_Active_Dialog (Event : Backend.Event_Id) return Boolean is
      Position : Registry.Cursor;
   begin
      if not Session.Accessible or else Modal.State not in Custom_Modal | Closing then
         return False;
      end if;
      Position := Registrations.Find (Event);
      return Registry.Has_Element (Position)
        and then Objects.Dialog_Root (Registry.Element (Position).Binding) = Modal.Root;
   end Belongs_To_Active_Dialog;

   procedure Dispatch_One (Event : Backend.Event_Id) is
      Position : Registry.Cursor;
      In_Modal : Boolean;

      procedure Set_Dispatching (Value : Boolean) is
      begin
         if In_Modal then Modal.Dispatching := Value;
         else Dispatching := Value; end if;
      end Set_Dispatching;
   begin
      if not Session.Accessible then return; end if;
      In_Modal := Modal.State /= Inactive;
      if Objects.Is_Busy or else (not In_Modal and then Dispatching)
        or else Modal.Dispatching then
         raise GUI_Error with "Reentrant event dispatch";
      end if;
      Position := Registrations.Find (Event);
      if not Registry.Has_Element (Position) then return; end if;

      -- Copy the registration; never retain a container reference over
      -- application code. A handler can destroy itself or its parent.
      declare
         Entry_Data : constant Registration := Registry.Element (Position);
         Root : constant Binding_Access := Objects.Dialog_Root (Entry_Data.Binding);
      begin
         if not Objects.Is_Alive (Entry_Data.Target.all) then return; end if;
         case Modal.State is
            when Inactive =>
               if Root /= null then return; end if;
            when Standard_Modal | Custom_Modal | Closing =>
               if Root = null then
                  Deferred.Append (Event);
                  return;
               end if;
               if Modal.State /= Custom_Modal or else Root /= Modal.Root then return; end if;
         end case;
         Set_Dispatching (True);
         begin
            if Entry_Data.Handler /= null then
               Entry_Data.Handler (Entry_Data.Target.all);
            else
               Entry_Data.Indexed_Handler (Entry_Data.Target.all, Entry_Data.Index);
            end if;
         exception
            when others => Set_Dispatching (False); raise;
         end;
         Set_Dispatching (False);
      end;
   end Dispatch_One;

   procedure Drain_Deferred is
      Position : Natural := 0;
      Event : Backend.Event_Id;
   begin
      while not Stop_Requested and then Position < Natural (Deferred.Length) loop
         Position := Position + 1;
         Event := Deferred.Element (Position);
         Dispatch_One (Event);
      end loop;
      Deferred.Clear;
   exception
      when others => Deferred.Clear; raise;
   end Drain_Deferred;

   procedure Dispatch (Event : Backend.Event_Id) is
   begin
      if not Session.Accessible or else Stop_Requested then return; end if;
      if Modal.State /= Inactive then
         Dispatch_One (Event);
      else
         if Objects.Is_Busy or else Dispatching then
            raise GUI_Error with "Reentrant event dispatch";
         end if;
         Drain_Deferred;
         if not Stop_Requested then Dispatch_One (Event); end if;
         Drain_Deferred;
      end if;
   exception
      when others =>
         if not Dispatching and then Modal.State = Inactive then Deferred.Clear; end if;
         raise;
   end Dispatch;

   function Is_Running return Boolean is (Running);
   function Is_Dispatching return Boolean is (Dispatching or else Modal.Dispatching);
   function Is_Stopping return Boolean is (Stop_Requested);
   procedure Request_Stop is
   begin
      Stop_Requested := True;
   end Request_Stop;

   procedure Run (Action : not null access procedure) is
   begin
      if Running or else Dispatching or else Modal.State /= Inactive then
         raise GUI_Error with "Nested event loop";
      end if;
      Running := True;
      Stop_Requested := False;
      begin
         Drain_Deferred;
         if not Stop_Requested then Action.all; end if;
      exception
         when others =>
            Running := False;
            Stop_Requested := False;
            Deferred.Clear;
            raise;
      end;
      Running := False;
      if Stop_Requested then Deferred.Clear; end if;
      Stop_Requested := False;
   end Run;

   procedure Begin_Modal (Root : not null Binding_Access; Kind : Modal_Kind) is
   begin
      if Stop_Requested then raise GUI_Error with "Application is stopping"; end if;
      if Modal.State /= Inactive then raise GUI_Error with "Nested modal dialog"; end if;
      Modal := (State => (if Kind = Standard then Standard_Modal else Custom_Modal),
                Root => Root, Dispatching => False);
   end Begin_Modal;

   procedure Finish_Modal is
   begin
      Modal := (others => <>);
   end Finish_Modal;

   function Active_Root return Binding_Access is (Modal.Root);
   function Active_Custom return Binding_Access is
     (if Modal.State = Custom_Modal then Modal.Root else null);

   procedure Mark_Closing (Root : not null Binding_Access) is
   begin
      if Modal.State /= Custom_Modal or else Root /= Modal.Root then
         raise GUI_Error with "Dialog is not modal";
      end if;
      Modal.State := Closing;
   end Mark_Closing;

   procedure Clear is
   begin
      Registrations.Clear;
      Deferred.Clear;
      Finish_Modal;
      Running := False;
      Dispatching := False;
      Stop_Requested := False;
      -- Last_Event deliberately survives application sessions.
   end Clear;
end NAT.GUI.Core.Events;
