with Ada.Finalization;

-- Blocking TCP stream API, independent of the GUI and application protocols.
package NAT.Net is
private
   -- Opaque per-object ownership, independent of NAT GUI bindings.
   type Net_Binding_Data is abstract tagged limited null record;
   type Net_Binding_Access is access all Net_Binding_Data'Class;

   type Managed_Net_Object is abstract new Ada.Finalization.Limited_Controlled with record
      Binding : Net_Binding_Access := null;
   end record;
end NAT.Net;
