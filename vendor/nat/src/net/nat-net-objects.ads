with Ada.Finalization;
with NAT.Net.Backend;

-- Private lifetime bridge shared by the two public controlled wrappers.
-- Connection and listener resources never borrow one another's lifetime.
private package NAT.Net.Objects is
   subtype Public_Object is Ada.Finalization.Limited_Controlled'Class;
   type Object_Access is access all Backend.Object_Type'Class;

   procedure Bind
     (Item    : in out Public_Object;
      Factory : not null access function return Backend.Object_Type'Class);

   function Native (Item : Public_Object) return not null Object_Access;
   function Is_Open (Item : Public_Object) return Boolean;
   procedure Close (Item : in out Public_Object);
   procedure Finalize (Item : in out Public_Object);
end NAT.Net.Objects;
