with Ada.Finalization;
with Ada.Streams;

-- Blocking TCP stream API, independent of the GUI and application protocols.
package NAT.Net is
   subtype Data_Type is Ada.Streams.Stream_Element_Array;
   subtype Port_Type is Natural range 0 .. 65_535;
   subtype Timeout_Type is Duration range 0.001 .. 3_600.0;
   Default_Timeout : constant Timeout_Type := 5.0;

   type Shutdown_Type is (Send, Receive, Both);

   Network_Error : exception;
   Timeout_Error : exception;

private
   -- Opaque per-object ownership, independent of NAT GUI bindings.
   type Net_Binding_Data is abstract tagged limited null record;
   type Net_Binding_Access is access all Net_Binding_Data'Class;

   type Managed_Net_Object is abstract new Ada.Finalization.Limited_Controlled with record
      Binding : Net_Binding_Access := null;
   end record;
end NAT.Net;
