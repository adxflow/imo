with Ada.Unchecked_Deallocation;
with NAT.GUI.Core.Events;
with NAT.GUI.Core.Session;

package body NAT.GUI.Core.Objects is
   type State_Type is (Unbound, Alive, Destroying);
   type Node_Type;
   type Node_Access is access all Node_Type;
   type Node_Type is new Binding_Data with record
      Object : Object_Access := null;
      State : State_Type := Unbound;
      Parent, First_Child, Next_Sibling : Node_Access := null;
      Modal_Root : Node_Access := null;
   end record;
   procedure Free_Object is new Ada.Unchecked_Deallocation
     (Backend.Object_Type'Class, Object_Access);
   procedure Free_Node is new Ada.Unchecked_Deallocation (Node_Type, Node_Access);

   Busy : Boolean := False;

   procedure Raise_Public (E : Ada.Exceptions.Exception_Occurrence) is
      use type Ada.Exceptions.Exception_Id;
   begin
      if Ada.Exceptions.Exception_Identity (E) = Backend.Backend_Error'Identity then
         raise GUI_Error with Ada.Exceptions.Exception_Message (E);
      end if;
      Ada.Exceptions.Reraise_Occurrence (E);
   end Raise_Public;

   function Is_Busy return Boolean is (Busy);

   procedure Enter_Operation is
   begin
      if Busy then raise GUI_Error with "Reentrant lifecycle operation"; end if;
      Busy := True;
   end Enter_Operation;

   function Reference (Item : Public_Object) return Binding_Access is
   begin
      if Item not in Managed_Object_Type'Class then
         raise GUI_Error with "Invalid NAT object";
      end if;
      return Managed_Object_Type'Class (Item).Binding;
   end Reference;

   function Node_Of (Item : Public_Object) return Node_Access is
     (Node_Access (Reference (Item)));

   function Native (Reference : Binding_Access) return not null Object_Access is
      N : Node_Access;
   begin
      Session.Check;
      if Busy then raise GUI_Error with "Lifecycle operation in progress"; end if;
      N := Node_Access (Reference);
      if N = null or else N.State /= Alive then raise GUI_Error with "Not alive"; end if;
      return N.Object;
   end Native;

   function Native (Item : Public_Object) return not null Object_Access is
   begin
      Session.Check;
      return Native (Reference (Item));
   end Native;

   function Is_Alive (Item : Public_Object) return Boolean is
      N : Node_Access;
   begin
      if not Session.Accessible then return False; end if;
      N := Node_Of (Item);
      return N /= null and then N.State = Alive and then N.Object.Object_Is_Alive;
   end Is_Alive;

   procedure Require_Empty (Item : Public_Object) is
      Checked : constant Object_Access := Native (Item);
      pragma Unreferenced (Checked);
   begin
      if Node_Of (Item).First_Child /= null then
         raise GUI_Error with "Set layout before creating children";
      end if;
   end Require_Empty;

   function Is_Within (Item, Ancestor : Binding_Access) return Boolean is
      Current : Node_Access := Node_Access (Item);
   begin
      while Current /= null loop
         if Binding_Access (Current) = Ancestor then return True; end if;
         Current := Current.Parent;
      end loop;
      return False;
   end Is_Within;

   function Dialog_Root (Item : Binding_Access) return Binding_Access is
      N : constant Node_Access := Node_Access (Item);
   begin
      return (if N = null then null else Binding_Access (N.Modal_Root));
   end Dialog_Root;

   -- Allocate the binding before invoking the factory. The object itself
   -- remains unbound until commit; a failed Create can be retried.
   function Prepare (Item : in out Public_Object) return not null Node_Access is
      N : Node_Access := Node_Of (Item);
   begin
      if N = null then
         N := new Node_Type;
         Managed_Object_Type'Class (Item).Binding := Binding_Access (N);
      elsif N.State /= Unbound then
         raise GUI_Error with "Already bound";
      end if;
      return N;
   end Prepare;

   procedure Link_Child (N, Parent : not null Node_Access; Modal_Root : Boolean) is
      Last : Node_Access := Parent.First_Child;
   begin
      N.Parent := Parent;
      N.Modal_Root := (if Modal_Root then N else Parent.Modal_Root);
      -- Preserve insertion order (including destruction order).
      if Last = null then
         Parent.First_Child := N;
      else
         while Last.Next_Sibling /= null loop Last := Last.Next_Sibling; end loop;
         Last.Next_Sibling := N;
      end if;
   end Link_Child;

   procedure Unlink (N : not null Node_Access) is
      Previous : Node_Access;
   begin
      if N.Parent /= null then
         if N.Parent.First_Child = N then
            N.Parent.First_Child := N.Next_Sibling;
         else
            Previous := N.Parent.First_Child;
            while Previous.Next_Sibling /= N loop
               Previous := Previous.Next_Sibling;
            end loop;
            Previous.Next_Sibling := N.Next_Sibling;
         end if;
      end if;
      N.Parent := null;
      N.Next_Sibling := null;
      N.Modal_Root := null;
   end Unlink;

   procedure Create_Root
     (Item : in out Public_Object;
      Factory : not null access function return Backend.Object_Type'Class) is
      N : Node_Access;
      Claimed, Entered : Boolean := False;
   begin
      Session.Claim;
      Claimed := True;
      Enter_Operation;
      Entered := True;
      N := Prepare (Item);
      N.Object := new Backend.Object_Type'Class'(Factory.all);
      N.State := Alive;
      Busy := False;
   exception
      when E : others =>
         if Entered then Busy := False; end if;
         if Claimed then Session.Release; end if;
         Raise_Public (E);
   end Create_Root;

   procedure Create_Child
     (Item : in out Public_Object;
      Parent : Public_Object;
      Factory : not null access function
        (Owner : in out Backend.Object_Type'Class;
         Events : Event_Array) return Backend.Object_Type'Class;
      Handlers : Handler_Array := (1 .. 0 => null);
      Modal_Root : Boolean := False) is
      N : Node_Access := null;
      Owner : Node_Access;
      Ids : Event_Array (Handlers'Range) := (others => Backend.No_Event);
      Entered : Boolean := False;
   begin
      Session.Check;
      Enter_Operation;
      Entered := True;
      Owner := Node_Of (Parent);
      if Owner = null or else Owner.State /= Alive then
         raise GUI_Error with "Parent not alive";
      end if;
      N := Prepare (Item);
      for I in Handlers'Range loop
         if Handlers (I) /= null then
            -- The tagged formal is a by-reference aliased view. Explicit
            -- finalization unregisters all these borrowed typed targets.
            Ids (I) := Events.Register
              (Binding_Access (N), Item'Unchecked_Access, Handlers (I));
         end if;
      end loop;
      N.Object := new Backend.Object_Type'Class'(Factory (Owner.Object.all, Ids));
      Link_Child (N, Owner, Modal_Root);
      N.State := Alive;
      Busy := False;
   exception
      when E : others =>
         -- Factory failures leave no live backend object (contract).
         -- Do not unregister an already-bound object's existing events.
         if N /= null and then N.State = Unbound then
            Events.Unregister_All (Binding_Access (N));
         end if;
         if Entered then Busy := False; end if;
         Raise_Public (E);
   end Create_Child;

   procedure Destroy_Node (N : not null Node_Access) is
   begin
      if N.State /= Alive then return; end if;
      N.State := Destroying;
      while N.First_Child /= null loop
         Destroy_Node (N.First_Child);
      end loop;
      N.Object.Object_Destroy;
      Events.Unregister_All (Binding_Access (N));
      Unlink (N);
      Free_Object (N.Object);
      N.State := Unbound;
   exception
      when others =>
         -- Backend failure before release is retryable. Successfully
         -- destroyed children stay unbound; the remaining tree is intact.
         N.State := Alive;
         raise;
   end Destroy_Node;

   procedure Destroy (Item : in out Public_Object) is
      N : Node_Access;
      Root : Boolean;
   begin
      if not Session.Accessible then return; end if;
      Enter_Operation;
      begin
         N := Node_Of (Item);
         if N = null or else N.State = Unbound then
            Busy := False;
            return;
         end if;
         Root := N.Parent = null;
         if Events.Active_Root /= null
           and then Is_Within (Events.Active_Root, Binding_Access (N)) then
            raise GUI_Error with "Cannot destroy active modal dialog or its owner";
         end if;
         if Root and then (Events.Is_Running or else Events.Is_Dispatching) then
            raise GUI_Error with "Cannot destroy active event session";
         end if;
         Destroy_Node (N);
      exception
         when others => Busy := False; raise;
      end;
      Busy := False;
      if Root then
         Events.Clear;
         Session.Release;
      end if;
   exception
      when E : Backend.Backend_Error => Raise_Public (E);
   end Destroy;

   procedure Finalize (Item : in out Public_Object) is
      N : Node_Access;
   begin
      Destroy (Item);
      N := Node_Of (Item);
      if N /= null then
         if N.State /= Unbound then raise GUI_Error with "Cannot finalize live binding"; end if;
         Managed_Object_Type'Class (Item).Binding := null;
         Free_Node (N);
      end if;
   end Finalize;
end NAT.GUI.Core.Objects;
