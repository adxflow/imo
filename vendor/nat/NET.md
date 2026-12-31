# NAT.Net — standalone TCP streams

NAT.Net is an independent Ada 2012 networking module in the IMO
`experiment/nat-web` branch. It does not import the NAT GUI, HTTP,
NATDB, or application code. NAT.Web uses its public Connections and Listeners
API for all TCP operations; NAT.Net has no dependency on HTTP.

## Object contract

```text
Driver_Type
Object_Type
  Connection_Type
  Listener_Type
```

- `NAT.Net`: common types, exceptions and private binding representation;
  no package body.
- `NAT.Net.Connections` and `NAT.Net.Listeners`: limited controlled public
  owners for TCP connections and listeners. They use the private
  `NAT.Net.Objects` bridge solely for typed ownership, dispatch and cleanup.
- `NAT.Net.Backend`: one private limited-interface contract, no package body.
- `NAT.Net.Backend.Native`: stateless native driver, concrete socket
  owners and complete transport implementation. Only its body imports
  GNAT.Sockets.
- `NAT.Net.Backend.Selected`: spec-only renaming of the native adapter.
  No runtime driver selection.

Network objects are noncopyable. A factory publishes a binding only on
success; partial construction is cleaned up by the controlled native
object. A live object cannot be overwritten by Connect/Create/Accept.
Close is idempotent and scope exit releases owned resources; an accepted
connection has an independent lifetime from its listener. No global
connection registry, GUI session, or protocol-specific state is used.

## Example

```ada
with Ada.Streams; use Ada.Streams;
with NAT.Net; use NAT.Net;
with NAT.Net.Connections; use NAT.Net.Connections;

procedure Main is
   Client : Connection_Type;
   Data   : Data_Type (1 .. 4) := (1, 2, 3, 4);
   Reply  : Data_Type (1 .. 4);
   Last   : Stream_Element_Offset;
begin
   Connect (Client, "127.0.0.1", 8090);
   Send (Client, Data);
   Receive (Client, Reply, Last);
   -- A TCP read can return fewer than four bytes.
   Close (Client);
end Main;
```

For a listener:

```ada
Create (Server, Port => 8090);
Accept_Connection (Server, Client);
-- Send/Receive on Client; the listener remains available.
Close (Client);
Close (Server);
```

## Transport semantics

- Blocking IPv4 TCP. Host accepts dotted IPv4, localhost or a DNS hostname
  resolved to its first IPv4 address. IPv6, UDP, TLS and application protocols
  are not implemented. DNS lookup uses the operating system resolver and
  is not bounded by the TCP connect timeout.
- Listener binds only to 127.0.0.1 by default; another local address must be
  explicitly supplied. Port 0 on Create requests a dynamically assigned
  port; Get_Port returns it. Connect rejects remote port 0.
- Timeout_Type ranges from 1 ms to one hour, with a default of 5 seconds.
  Connect and Accept use the runtime's timed selector operations. Receive
  performs one blocking socket read with a receive timeout. Send loops
  over partial writes with a monotonic total write deadline (subject to
  the operating system's socket timeout granularity).
- Receive returns the inclusive last assigned index; for a nonempty
  buffer, Last = Data'First - 1 is orderly peer EOF, not an exception.
  A read may return fewer bytes than requested and does not imply a
  complete application message. Empty buffers are no-ops (empty receive
  returns Data'Last). Nonempty buffers whose first index is
  Stream_Element_Offset'First are rejected because EOF cannot be represented.
- Shutdown (Send) sends TCP EOF to the peer after queued outgoing bytes while
  allowing the local side to receive. Shutdown (Receive) disables local
  reads, with subsequent nonempty Receive reporting EOF. Both disables both
  directions; repeating an already disabled direction is a no-op on an
  open connection. A nonempty Send after send shutdown raises Network_Error.
  Shutdown does not release the socket; Is_Open remains true until Close.
- Send writes every byte or raises; a failed write may have transmitted a
  prefix. The caller should close a failed stream instead of blindly
  retrying the original message. Network_Error reports other native network
  failures, closed/already-bound objects or invalid addresses; Timeout_Error
  reports a timed-out operation. A read/accept timeout leaves the object
  reusable. Is_Open describes local resource ownership, not a peer's liveness.
- A public object is owned by the caller; simultaneous operations on the
  same object, cancellation of an in-progress operation and async I/O are
  out of scope. Independent clients/listeners have separate resources.
  The example echo server handles one connection at a time.
- The standalone network APIs do not perform authentication, encryption,
  access control or application-level input validation. The tests and examples
  use only loopback.

## Build and tests

From IMO's root:

```sh
./vendor/nat/tests/run-net.sh
```

The test script runs both assertion configurations with separate object and
executable directories (`obj/net/<mode>` and `bin/net/<mode>`). The Ada test checks
unbound/closed states, duplicate binding, rejected port zero, bind failure,
dynamic ports, accept/read timeout and recovery, binary round trip with
non-1-based bounds, empty buffers, accepted connection lifetime, EOF,
idempotent close, refused connection, and automatic cleanup/rebind.
It also checks all three Shutdown modes, half-close replies, EOF, repeated
shutdowns, explicit Close and reopening without stale shutdown state.
Python launches actual Ada processes against both Ada and independent
Python TCP peers, including a single Ada send larger than 1 MiB, fragmented
binary echoes, half-close, idle and disconnected peers, and a load test
checking unique per-connection payloads and process termination. The default
workload is 2,000 connections per assertion mode, half sequential and half
from eight parallel clients.

```sh
NAT_NET_REQUESTS=100000 NAT_NET_WORKERS=16 ./vendor/nat/tests/run-net.sh
```

Linux descriptor counts must return to the idle baseline; RSS is reported,
not asserted against an allocator-specific limit. Large workloads depend
on the host's socket and ephemeral port resources. The Python harness uses
POSIX pipe readiness and Python 3; Windows execution has not been verified.

To run the example after building:

```sh
./vendor/nat/bin/net/enabled/net_echo_server 8090
# In another terminal:
./vendor/nat/bin/net/enabled/net_echo_client 8090
```

The echo server accepts an optional second argument limiting connection
count (zero or omitted means unlimited); a port of 0 requests an ephemeral
port. Both examples use loopback.

**Verification status:** the user compiled both assertion configurations and
reported successful interoperability, shutdown and 100,000-connection load
runs. The separate executable directories and HTTP integration still require
a fresh build and runtime verification with GNAT/GPRbuild.
