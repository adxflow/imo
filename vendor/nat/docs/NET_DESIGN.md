# NAT.Net — Design

## Scope and principles

NAT.Net is a standalone Ada 2012 library for blocking IPv4 TCP streams.
It has no dependency on GUI, Database or Web. The root NAT package
provides only the namespace. NAT.Web is a consumer of the public network
API; HTTP framing, request handling, authentication, TLS and application
protocols do not belong in Net.

The design follows the existing limited-interface object model. Keep the
public API small, the public backend contract spec-only, backend selection
at build time and native socket operations in the concrete backend. Do not
introduce a framework-wide Core, runtime driver registry or connection pool.

## Package structure

```text
src/net/
  nat-net.ads                         Private object base
  nat-net-connections.ads/.adb         Public TCP connection owner
  nat-net-listeners.ads/.adb            Public TCP listener owner
  nat-net-objects.ads/.adb             Private ownership bridge
  backend/
    nat-net-backend.ads                Public types, exceptions and limited interfaces
    native/
      nat-net-backend-native.ads/.adb   GNAT.Sockets adapter
      nat-net-backend-selected.ads     Compile-time package renaming
```

Only the body of NAT.Net.Backend.Native imports GNAT.Sockets. The root Net
spec imports Ada.Finalization; it has no package body.

```text
Application / NAT.Web
          |
  NAT.Net.Connections / NAT.Net.Listeners
          |
    NAT.Net.Objects (private)
          |
    NAT.Net.Backend (public contract)
          |
    NAT.Net.Backend.Selected
          |
    NAT.Net.Backend.Native
          |
    GNAT.Sockets / OS TCP stack
```

The public wrappers use the types from the backend contract and the selected adapter
for factory calls. The Objects package knows the contract, not the native
implementation. It does not perform socket I/O or protocol processing.

## Object hierarchy

The public objects derive from Ada limited controlled types and are not
copyable. Their private completions share Managed_Net_Object, which carries
an opaque binding pointer; each bound object owns its own native resource.

```text
Ada.Finalization.Limited_Controlled
  Managed_Net_Object (private NAT.Net type)
    Connection_Type (NAT.Net.Connections)
    Listener_Type   (NAT.Net.Listeners)
```

The backend contract has a separate factory interface and object interfaces:

```text
Driver_Type
  Connection_Connect -> Connection_Type'Class
  Listener_Create    -> Listener_Type'Class

Object_Type
  Object_Close
  Object_Is_Open
  Connection_Type (limited interface)
    Connection_Send
    Connection_Receive
    Connection_Shutdown
  Listener_Type (limited interface)
    Listener_Accept -> Connection_Type'Class
    Listener_Get_Port
```

The native implementation of the interfaces is:

```text
Native_Driver implements Driver_Type (stateless)
Socket_Object implements Object_Type (limited controlled)
  Handle : GNAT.Sockets.Socket_Type
  Native_Connection implements Connection_Type
    Send_Shutdown, Receive_Shutdown : Boolean
  Native_Listener implements Listener_Type
```

Native_Driver is a stateless aliased instance; calling Driver does not create
a session or register socket objects. NAT.Net.Backend.Selected renames the
native adapter; no backend runtime selection exists.

## Resource ownership and lifecycle

A wrapper begins unbound. Connect, Create and Accept_Connection call
Objects.Bind with a limited class-wide factory. Bind first rejects an
already-bound destination, allocates a private binding, builds the
concrete backend object in place, and publishes the binding only after
successful acquisition. On failure it releases any unpublished allocation.
The native controlled object also protects partial acquisition of sockets.

```text
Unbound -- successful Connect / Create / Accept --> Open
Unbound <-- failed acquisition ------------------- Unbound
Open    -- Close --------------------------------> Unbound
Open    -- scope exit: Finalize -----------------> resource released
```

A listener and an accepted connection have independent lifetimes.
Accept_Connection validates its destination before consuming a pending
connection. Closing the listener does not close previously accepted
connections. Closing a connection does not close or affect its listener.

Objects.Native checks for a live binding before dispatch. Is_Open reflects
local ownership, not whether a peer is connected or a stream is readable.
Close first detaches the wrapper, closes the native object and releases the
private allocations. The native object clears its handle before invoking
Close_Socket; a failing OS close is never retried on a potentially reused
descriptor. Explicit Close propagates native Network_Error; finalization
suppresses that error so a second close is not attempted. Closing an unbound
wrapper is a no-op.

## Transport types and operations

| Shared type | Ada representation |
| --- | --- |
| Data_Type | Ada.Streams.Stream_Element_Array |
| Port_Type | Natural range 0 .. 65_535 |
| Timeout_Type | Duration range 0.0 .. Duration'Last |
| Shutdown_Type | Send, Receive, Both |

Every timed operation requires an explicit caller-supplied timeout. Zero
means an immediate, non-waiting attempt; expired operations raise Timeout_Error.
The API transfers bytes directly,
including NUL and non-text data; it does not convert them to String,
append separators or assume one read corresponds to an application message.

### Connect and listen

Outgoing connections reject remote port zero. Resolve accepts an IPv4
literal, localhost or a DNS hostname resolved to the first IPv4 address.
Empty host strings and embedded NUL are rejected. DNS lookup uses the OS
resolver; it is not bounded by the connect timeout.

Listener.Create defaults to 127.0.0.1. Port zero requests an OS-assigned port,
available through Get_Port. The native adapter enables address reuse and
listens with a backlog of 64. Connect and Accept use nonblocking sockets.
Connect waits for write/exception readiness and checks SO_ERROR before
publishing the object; Accept waits for read readiness on would-block.
Expiration raises Timeout_Error and aborted status raises Network_Error.
A failed factory leaves its destination unbound.

### Send and Receive

Send loops over partial socket writes until the entire byte array is sent
or an exception is raised. It measures elapsed time using Ada.Real_Time
and uses the remaining budget for the selector when a nonblocking write
would block. Waits are sliced into bounded OS-compatible intervals, so
even Duration'Last does not overflow a native timeout or an absolute
deadline. A failed send may have transferred a prefix; callers must not
blindly retry the entire message.

Receive performs one successful native read; on would-block the adapter
waits for readiness within the remaining budget. Zero-timeout operations
never enter a blocking wait.
Last is the inclusive final index written. For a nonempty buffer,
Last = Data'First - 1 represents EOF, not an exception. The caller must
process only the returned slice; message framing and any overall
multi-read deadline are the caller's responsibility.

An empty send is a no-op, and an empty receive sets Last to Data'Last.
For nonempty buffers, both operations reject Stream_Element_Offset'First
as the first index, because an index one below it cannot represent EOF.
A receive timeout does not close the object; a listener remains usable
after an accept timeout.

### Half-close

Shutdown is distinct from Close. Native_Connection tracks each disabled
direction independently and changes its flags only after a successful
operating-system shutdown.

| Mode | Result on subsequent nonempty operations |
| --- | --- |
| Send | Send raises Network_Error; Receive remains available |
| Receive | Receive returns EOF; Send remains available |
| Both | Send raises Network_Error; Receive returns EOF |

Repeating an already-disabled direction is a no-op on an open connection.
Is_Open stays true until Close. A new connection has both shutdown flags
clear, even after reusing the same public wrapper.

## Error and concurrency contract

Network_Error reports invalid or closed/bound objects, invalid endpoints
and native network failures. Timeout_Error reports expired timed
operations and native temporary-unavailable or connection-timeout socket
errors. Native socket and host errors preserve their messages when translated.
Ordinary EOF is an expected stream condition.

The library does not serialize simultaneous calls on the same connection
or listener. Concurrent clients may use independent objects, but the
caller owns task coordination, cancellation policies and application state.
There is no asynchronous API, worker scheduler, TLS, UDP or IPv6 support.
The echo server is intentionally sequential; parallel client tests do not
imply an automatically concurrent server implementation.

## Build and verification

`nat_net.gpr` imports only `nat.gpr` and owns the Net source directories,
examples and tests. The selected adapter is native. The project keeps
object and executable directories separate by assertion mode.

```sh
gprbuild -p -P nat_net.gpr
./tests/net/run.sh
```

The Ada test covers initialization, failure rollback, lifetimes, binary
transfers, timeouts, EOF, half-close and reopening. The Python harness checks
actual Ada processes against independent TCP peers and under sequential
and parallel client load, including large and fragmented binary transfers.
Descriptor cleanup is asserted on Linux; RSS is reported.

See [NET.md](NET.md) for examples, operational limits and test commands.
