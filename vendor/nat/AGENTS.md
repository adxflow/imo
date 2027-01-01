# NAT — Agent and contributor guide

Repository: adxflow/nat. NAT is a modular Native Ada Toolkit, not a framework.
The root NAT package is empty. Read DESIGN.md and the module design guides
before changing behavior. Keep the documentation focused on the current API,
architecture and module-specific builds/tests.
Track toolkit releases through Git only; do not embed toolkit version numbers
in source code, examples, tests, documentation or build metadata. Native
dependency requirements, protocol identifiers and persistence format markers
are independent of toolkit releases.

- Keep native GUI, Database and Net independent. Web may depend on Net;
  only the browser GUI backend may use Web. No framework-wide Core or driver registry.
- Ada 2012, idiomatic limited controlled objects, compile-time backend
  selection, no runtime factories for backend selection.
- GUI: keep the single private nat-gui-backend.ads contract (spec only).
  Preserve object ownership, session owner-task requirements, deferred
  event identities, callback exception propagation, silent setters and
  native toolkit behavior. Concrete native adapters do not import GUI.Core,
  public widgets or sibling backends. See docs/GUI_DESIGN.md.
- Database: retain nat-database-backend.ads as the public spec-only contract.
  Preserve separate connection/statement lifetimes, 1-based typed Set/Get,
  the six native data types, distinct NULL/empty values, native Open options,
  independent driver implementations and Native transaction/persistence semantics.
  No common DB Core, statement access types or new SQL dialect abstraction.
  See docs/DATABASE_DESIGN.md and docs/NATIVE_SQL.md.
- Net/Web: retain transport ownership, HTTP framing/limits, and error and
  cleanup contracts. Net.Backend owns the common types and exceptions; timed
  operations take a nonnegative explicit Duration budget. Private HTTP uses
  the public Net API, not a platform socket binding. Keep the loopback defaults and experimental
  single-user browser GUI limitations. See docs/NET.md and docs/NET_DESIGN.md.
- Keep module-specific examples, regression suites and runners together in
  the corresponding module directories under tests/. Extend existing
  coverage rather than changing established lifecycle or transport contracts.
- Preserve build-time source separation, consistent private native ABI names
  and the Native persistence format. Use NAT_DATABASE_ for native database
  settings. Perform Ada builds and runtime tests only when explicitly requested.

Use README.md for the module-specific test commands. Static architecture
checks: python3 tests/check-modules.py.
