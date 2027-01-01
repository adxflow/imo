# NAT module boundaries

NAT is a toolkit. The root package is empty. No common global Core, global
object registry, driver manager, database singleton, base application class
or mandatory event loop is provided. Modules use their existing object
lifecycles and are individually buildable.

- GUI: public widget API, private Core, one private backend contract and
  independent native adapters. Browser GUI alone uses the HTTP API.
- Database: preserve the public spec-only Backend contract, compile-time
  Selected renaming and native driver overloads. No shared implementation
  or Core; each driver owns its resources, Connection and Statement remain
  separate. Native persistence keeps its original on-disk format.
- Net: limited controlled TCP connections/listeners, public spec-only backend contract.
  See [Net design](docs/NET_DESIGN.md).
- Web: request/response/server API, private HTTP framing, transport via Net.

Each module GPR owns distinct source directories. The common root GPR owns
only nat.ads. Native GUI and Database do not import Net or Web. HTTP does
not import GUI or Database. The browser GUI is a separate project variant,
which imports the HTTP project without making the desktop GUI dependent on
HTTP. Applications compose the modules directly; there is no shared application layer.

Native driver settings use the NAT_DATABASE_ prefix. Keep private C ABI names
consistent across Ada imports and C implementations. Preserve the Native
snapshot encoding; package and identifier naming is not part of that format.
See README.md for module-specific builds and tests.
