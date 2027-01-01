with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
with NAT.GUI.Core.Events;

package body NAT.GUI.Application is
   package Objects renames NAT.GUI.Core.Objects;
   package Events renames NAT.GUI.Core.Events;
   type Application_Access is access all Backend.Application_Type'Class;

   function Native (Item : Application_Type) return not null Application_Access is
     (Application_Access (Objects.Native (Item)));

   function Is_Alive (Item : Application_Type) return Boolean is (Objects.Is_Alive (Item));

   procedure Destroy (Item : in out Application_Type) is
   begin
      Objects.Destroy (Item);
   end Destroy;

   overriding procedure Finalize (Item : in out Application_Type) is
   begin
      Objects.Finalize (Item);
   end Finalize;

   procedure Create (Item : in out Application_Type) is
      function Factory return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         Driver.Driver_Set_Event_Callbacks (Events.Dispatch'Access, Events.Belongs_To_Active_Dialog'Access);
         return Driver.Application_Create;
      end Factory;
   begin
      Objects.Create_Root (Item, Factory'Access);
   end Create;

   procedure Run (Item : in out Application_Type) is
      Object : constant Application_Access := Native (Item);
      procedure Enter_Loop is
      begin
         Object.Application_Run;
      end Enter_Loop;
   begin
      Events.Run (Enter_Loop'Access);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Run;

   procedure Stop (Item : in out Application_Type) is
      Object : constant Application_Access := Native (Item);
      Dialog : constant Binding_Access := Events.Active_Custom;
   begin
      if not Events.Is_Running or else Events.Is_Stopping then return; end if;
      -- Cancel an active custom modal before stopping the application,
      -- including a modal opened while draining the deferred event queue.
      if Dialog /= null then
         Backend.Dialog_Type'Class (Objects.Native (Dialog).all).Dialog_End_Modal (Backend.Cancelled);
         Events.Mark_Closing (Dialog);
      end if;
      Object.Application_Stop;
      Events.Request_Stop;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Stop;
end NAT.GUI.Application;
