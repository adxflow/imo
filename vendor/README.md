# Vendored dependencies

## NAT — Native Ada Application Toolkit

- Upstream: https://github.com/adxflow/nat
- Snapshot: `e43bd34b51880c2834dcd5b94f1534005eb8f2fa`
- Source tree: `vendor/nat/`

This directory contains the complete tracked source tree of that upstream
commit, including its documentation, examples, tests and build scripts.
It is stored as ordinary files, not a submodule. No external NAT checkout
or network access is needed to build the IMO GUI.

NAT remains an independent project. Update this copy deliberately from a
known upstream commit and record its SHA here. Keep upstream files intact
and never commit generated build outputs. IMO's default build does not use NAT.

GNAT/GPRbuild and the chosen native toolkit's system development libraries
(GTK 3 or wxWidgets) are still required for the native GUI.
