with Ada.Finalization;

package NAT is
   GUI_Error : exception;
   Version : constant String := "0.6.0";
private
   -- Opaque storage owned by Core.Objects. The root package has no
   -- dependency on its children or on a backend.
   type Binding_Data is abstract tagged limited null record;
   type Binding_Access is access all Binding_Data'Class;

   type Managed_Object_Type is abstract new Ada.Finalization.Limited_Controlled with record
      Binding : Binding_Access := null;
   end record;
end NAT;
