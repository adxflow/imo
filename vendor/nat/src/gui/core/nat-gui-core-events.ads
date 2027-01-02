with NAT.GUI.Backend;
with NAT.GUI.Core.Objects;

package NAT.GUI.Core.Events is
   function Register
     (Binding : not null Binding_Access;
      Target : not null Objects.Target_Access;
      Handler : not null Objects.Handler_Type) return Backend.Event_Id;
   function Register_Indexed
     (Binding : not null Binding_Access;
      Target : not null Objects.Target_Access;
      Handler : not null Objects.Indexed_Handler_Type;
      Index : Positive) return Backend.Event_Id;
   procedure Unregister (Event : Backend.Event_Id);
   procedure Unregister_All (Binding : Binding_Access);
   procedure Dispatch (Event : Backend.Event_Id);
   function Belongs_To_Active_Dialog (Event : Backend.Event_Id) return Boolean;

   -- Application loop state and deferred event delivery.
   procedure Run (Action : not null access procedure);
   function Is_Running return Boolean;
   function Is_Dispatching return Boolean;
   function Is_Stopping return Boolean;
   procedure Request_Stop;
   procedure Clear;

   -- The modal root is owned by Objects; its destruction is forbidden
   -- throughout the modal scope, including the closing phase.
   type Modal_Kind is (Standard, Custom);
   procedure Begin_Modal (Root : not null Binding_Access; Kind : Modal_Kind);
   procedure Finish_Modal;
   function Active_Root return Binding_Access;
   function Active_Custom return Binding_Access;
   procedure Mark_Closing (Root : not null Binding_Access);
end NAT.GUI.Core.Events;
