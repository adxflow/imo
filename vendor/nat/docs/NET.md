# NAT.Net — standalone TCP streams

NAT.Net is an independent Ada 2012 networking module. It does not import NAT.GUI, NAT.Web,
or NAT.Database. NAT.Web uses its public Connections and Listeners
API for all TCP operations; NAT.Net has no dependency on HTTP.

See [NET_DESIGN.md](NET_DESIGN.md) for the internal ownership model,
backend contract and transport invariants.

## Object contract

```text
Driver_Type
Object_Type
  Connection_Type
  Listener_Type
```

- `NAT.Net`: only the private binding representation; no package body.
- `NAT.Net.Connections` and `NAT.Net.Listeners`: limited controlled public
  owners for TCP connections and listeners. They use the private
  `NAT.Net.Objects` bridge solely for typed ownership, dispatch and cleanup.
- `NAT.Net.Backend`: one public, spec-only limited-interface contract containing
  all common transport types and exceptions. The owned Connections and Listeners
  wrappers remain the usual application API.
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
with NAT.Net.Backend;
with NAT.Net.Connections; use NAT.Net.Connections;

procedure Main is
   package Net renames NAT.Net.Backend;
   Client : Connection_Type;
   Data   : Net.Data_Type (1 .. 4) := (1, 2, 3, 4);
   Reply  : Net.Data_Type (1 .. 4);
   Last   : Stream_Element_Offset;
begin
   Connect (Client, "127.0.0.1", 8090, Timeout => 5.0);
   Send (Client, Data, Timeout => 5.0);
   Receive (Client, Reply, Last, Timeout => 5.0);
   -- A TCP read can return fewer than four bytes.
   Close (Client);
end Main;
```

For a listener:

```ada
Create (Server, Port => 8090);
Accept_Connection (Server, Client, Timeout => 5.0);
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
- `Timeout_Type` ranges from 0.0 to `Duration'Last`; every Connect, Send,
  Receive and Accept call must supply its timeout explicitly. Zero attempts
  the operation without waiting: if not immediately possible, Timeout_Error
  is raised. The native adapter uses nonblocking sockets, readiness selectors
  and a monotonic elapsed-time budget, waiting in bounded OS-compatible slices
  for long durations. Send uses one total budget across partial writes;
  Receive returns after one successful read. DNS resolution is not timed.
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

From the NAT repository root:

```sh
gprbuild -p -P nat_net.gpr
./tests/net/run.sh
```

The test script runs both assertion configurations with separate object and
executable directories (`obj/net/<mode>` and `bin/net/<mode>`). The Ada test checks
unbound/closed states, duplicate binding, rejected port zero, bind failure,
dynamic ports, accept/read timeout and recovery, zero and full-range timeout
values, binary round trip with non-1-based bounds, empty buffers, accepted connection lifetime, EOF,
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
NAT_NET_REQUESTS=100000 NAT_NET_WORKERS=16 ./tests/net/run.sh
```

Linux descriptor counts must return to the idle baseline; RSS is reported,
not asserted against an allocator-specific limit. Large workloads depend
on the host's socket and ephemeral port resources. The Python harness uses
POSIX pipe readiness and Python 3; Windows execution has not been verified.

To run the example after building:

```sh
./bin/net/enabled/net_echo_server 8090
# In another terminal:
./bin/net/enabled/net_echo_client 8090
```

The echo server accepts an optional second argument limiting connection
count (zero or omitted means unlimited); a port of 0 requests an ephemeral
port. Both examples use loopback.
