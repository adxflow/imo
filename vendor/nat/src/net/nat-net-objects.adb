with Ada.Unchecked_Deallocation;

package body NAT.Net.Objects is
   type Binding_Type is new Net_Binding_Data with record
      Object : Object_Access := null;
   end record;
   type Binding_Pointer is access all Binding_Type;

   procedure Free_Object is new Ada.Unchecked_Deallocation
     (Backend.Object_Type'Class, Object_Access);
   procedure Free_Binding is new Ada.Unchecked_Deallocation
     (Binding_Type, Binding_Pointer);

   function Reference (Item : Public_Object) return Binding_Pointer is
   begin
      if Item not in Managed_Net_Object'Class then
         raise Backend.Network_Error with "Invalid network object";
      end if;
      return Binding_Pointer (Managed_Net_Object'Class (Item).Binding);
   end Reference;

   function Is_Open (Item : Public_Object) return Boolean is
      B : constant Binding_Pointer := Reference (Item);
   begin
      return B /= null and then B.Object /= null and then B.Object.Object_Is_Open;
   end Is_Open;

   function Native (Item : Public_Object) return not null Object_Access is
      B : constant Binding_Pointer := Reference (Item);
   begin
      if B = null or else B.Object = null or else not B.Object.Object_Is_Open then
         raise Backend.Network_Error with "Network object is closed";
      end if;
      return B.Object;
   end Native;

   procedure Bind
     (Item    : in out Public_Object;
      Factory : not null access function return Backend.Object_Type'Class) is
      B : Binding_Pointer := null;
   begin
      if Reference (Item) /= null then
         raise Backend.Network_Error with "Network object is already bound";
      end if;
      -- Allocate ownership before acquisition. Publish only after success.
      B := new Binding_Type;
      B.Object := new Backend.Object_Type'Class'(Factory.all);
      Managed_Net_Object'Class (Item).Binding := Net_Binding_Access (B);
   exception
      when others =>
         if B /= null then
            Free_Object (B.Object);
            Free_Binding (B);
         end if;
         raise;
   end Bind;

   procedure Close (Item : in out Public_Object) is
      B : Binding_Pointer := Reference (Item);
   begin
      if B = null then return; end if;
      Managed_Net_Object'Class (Item).Binding := null;
      begin
         B.Object.Object_Close;
      exception
         when others =>
            Free_Object (B.Object);
            Free_Binding (B);
            raise;
      end;
      Free_Object (B.Object);
      Free_Binding (B);
   end Close;

   procedure Finalize (Item : in out Public_Object) is
   begin
      Close (Item);
   exception
      when Backend.Network_Error => null;
   end Finalize;
end NAT.Net.Objects;
