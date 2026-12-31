with Ada.Finalization;
with Ada.Streams;

package NAT.Net.Connections is

   type Connection_Type is new Ada.Finalization.Limited_Controlled with private;

   procedure Connect
     (Item    : in out Connection_Type;
      Host    : String;
      Port    : Port_Type;
      Timeout : Timeout_Type := Default_Timeout);

   procedure Send
     (Item    : in out Connection_Type;
      Data    : Data_Type;
      Timeout : Timeout_Type := Default_Timeout);

   procedure Receive
     (Item    : in out Connection_Type;
      Data    : out Data_Type;
      Last    : out Ada.Streams.Stream_Element_Offset;
      Timeout : Timeout_Type := Default_Timeout);

   -- Shutdown does not release the connection; Close still owns that task.
   procedure Shutdown
     (Item : in out Connection_Type;
      Mode : Shutdown_Type);

   procedure Close (Item : in out Connection_Type);
   function Is_Open (Item : Connection_Type) return Boolean;

private
   type Connection_Type is new Managed_Net_Object with null record;
   overriding procedure Finalize (Item : in out Connection_Type);
end NAT.Net.Connections;
