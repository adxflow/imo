with Ada.Exceptions;
with Ada.Finalization;
with NAT.GUI.Backend;

package NAT.GUI.Core.Objects is
   -- The visible public ancestors stay Limited_Controlled. The common
   -- private full view carries the opaque binding.
   subtype Public_Object is Ada.Finalization.Limited_Controlled'Class;
   type Target_Access is access all Public_Object;
   type Object_Access is access all Backend.Object_Type'Class;

   type Handler_Type is access procedure (Target : in out Public_Object);
   type Indexed_Handler_Type is access procedure (Target : in out Public_Object; Index : Positive);
   type Handler_Array is array (Positive range <>) of Handler_Type;
   type Event_Array is array (Positive range <>) of Backend.Event_Id;

   ------------------------------------------------------------------------
   -- Creation
   ------------------------------------------------------------------------

   procedure Create_Root
     (Item : in out Public_Object;
      Factory : not null access function return Backend.Object_Type'Class);

   procedure Create_Child
     (Item : in out Public_Object;
      Parent : Public_Object;
      Factory : not null access function
        (Owner : in out Backend.Object_Type'Class;
         Events : Event_Array) return Backend.Object_Type'Class;
      Handlers : Handler_Array := (1 .. 0 => null);
      Modal_Root : Boolean := False);

   ------------------------------------------------------------------------
   -- Validated access
   ------------------------------------------------------------------------

   function Is_Alive (Item : Public_Object) return Boolean;
   function Is_Busy return Boolean;
   function Reference (Item : Public_Object) return Binding_Access;
   function Native (Item : Public_Object) return not null Object_Access;
   function Native (Reference : Binding_Access) return not null Object_Access;
   procedure Require_Empty (Item : Public_Object);

   ------------------------------------------------------------------------
   -- Ownership and lifetime
   ------------------------------------------------------------------------

   -- Binding references are internal borrowed references. They must be
   -- removed from event/modal state before the owning wrapper is finalized.
   function Is_Within (Item, Ancestor : Binding_Access) return Boolean;
   function Dialog_Root (Item : Binding_Access) return Binding_Access;
   procedure Destroy (Item : in out Public_Object);
   procedure Finalize (Item : in out Public_Object);

   -- Translate backend exceptions without replacing application exceptions.
   procedure Raise_Public (E : Ada.Exceptions.Exception_Occurrence)
     with No_Return;
end NAT.GUI.Core.Objects;
