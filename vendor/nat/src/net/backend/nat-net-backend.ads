with Ada.Streams;

-- One contract for network drivers; no native handles or HTTP concepts.
package NAT.Net.Backend is

   Network_Error : exception;
   Timeout_Error : exception;

   ------------------------------------------------------------------------
   -- Common Types
   ------------------------------------------------------------------------

   subtype Data_Type is Ada.Streams.Stream_Element_Array;
   subtype Port_Type is Natural range 0 .. 65_535;
   subtype Timeout_Type is Duration range 0.0 .. Duration'Last;

   type Shutdown_Type is (Send, Receive, Both);

   -- Timeout is a caller-selected wait budget; zero is a non-waiting attempt.
   -- DNS resolution is outside the connect wait budget.

   ------------------------------------------------------------------------
   -- Driver
   ------------------------------------------------------------------------

   type Driver_Type is limited interface;

   ------------------------------------------------------------------------
   -- Object
   ------------------------------------------------------------------------

   type Object_Type is limited interface;

   -- Close releases the resource and is idempotent.
   procedure Object_Close (Item : in out Object_Type) is abstract;
   function Object_Is_Open (Item : Object_Type) return Boolean is abstract;

   ------------------------------------------------------------------------
   -- Connection
   ------------------------------------------------------------------------

   type Connection_Type is limited interface and Object_Type;

   function Connection_Connect
     (Driver  : in out Driver_Type;
      Host    : String;
      Port    : Port_Type;
      Timeout : Timeout_Type)
      return Connection_Type'Class is abstract;

   -- Send writes all bytes or raises an exception; a failed write may have
   -- transferred a prefix. Receive performs one read, not a message read.
   -- Last = Data'First - 1 denotes EOF for a nonempty buffer.
   procedure Connection_Send
     (Item    : in out Connection_Type;
      Data    : Data_Type;
      Timeout : Timeout_Type) is abstract;

   procedure Connection_Receive
     (Item    : in out Connection_Type;
      Data    : out Data_Type;
      Last    : out Ada.Streams.Stream_Element_Offset;
      Timeout : Timeout_Type) is abstract;

   -- Disable the selected direction(s) without releasing the resource.
   -- Repeating a disabled direction is a no-op. A nonempty Send after
   -- shutdown of Send raises Network_Error; Receive after shutdown of
   -- Receive returns EOF. Object_Close is still required.
   procedure Connection_Shutdown
     (Item : in out Connection_Type;
      Mode : Shutdown_Type) is abstract;

   ------------------------------------------------------------------------
   -- Listener
   ------------------------------------------------------------------------

   type Listener_Type is limited interface and Object_Type;

   -- Port 0 asks the operating system to choose a free local port.
   function Listener_Create
     (Driver : in out Driver_Type;
      Port   : Port_Type;
      Host   : String := "127.0.0.1")
      return Listener_Type'Class is abstract;

   function Listener_Accept
     (Item    : in out Listener_Type;
      Timeout : Timeout_Type)
      return Connection_Type'Class is abstract;

   function Listener_Get_Port (Item : Listener_Type) return Port_Type is abstract;

end NAT.Net.Backend;
