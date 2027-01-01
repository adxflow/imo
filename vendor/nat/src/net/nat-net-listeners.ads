with Ada.Finalization;
with NAT.Net.Backend;
with NAT.Net.Connections;

package NAT.Net.Listeners is

   type Listener_Type is new Ada.Finalization.Limited_Controlled with private;

   procedure Create
     (Item : in out Listener_Type;
      Port : Backend.Port_Type;
      Host : String := "127.0.0.1");

   procedure Accept_Connection
     (Item       : in out Listener_Type;
      Connection : in out Connections.Connection_Type;
      Timeout    : Backend.Timeout_Type);

   function Get_Port (Item : Listener_Type) return Backend.Port_Type;
   procedure Close (Item : in out Listener_Type);
   function Is_Open (Item : Listener_Type) return Boolean;

private
   type Listener_Type is new Managed_Net_Object with null record;
   overriding procedure Finalize (Item : in out Listener_Type);
end NAT.Net.Listeners;
