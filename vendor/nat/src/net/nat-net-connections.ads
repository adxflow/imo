with Ada.Finalization;
with Ada.Streams;
with NAT.Net.Backend;

package NAT.Net.Connections is

   type Connection_Type is new Ada.Finalization.Limited_Controlled with private;

   procedure Connect
     (Item    : in out Connection_Type;
      Host    : String;
      Port    : Backend.Port_Type;
      Timeout : Backend.Timeout_Type);

   procedure Send
     (Item    : in out Connection_Type;
      Data    : Backend.Data_Type;
      Timeout : Backend.Timeout_Type);

   procedure Receive
     (Item    : in out Connection_Type;
      Data    : out Backend.Data_Type;
      Last    : out Ada.Streams.Stream_Element_Offset;
      Timeout : Backend.Timeout_Type);

   -- Shutdown does not release the connection; Close still owns that task.
   procedure Shutdown
     (Item : in out Connection_Type;
      Mode : Backend.Shutdown_Type);

   procedure Close (Item : in out Connection_Type);
   function Is_Open (Item : Connection_Type) return Boolean;

private
   type Connection_Type is new Managed_Net_Object with null record;
   overriding procedure Finalize (Item : in out Connection_Type);
end NAT.Net.Connections;
