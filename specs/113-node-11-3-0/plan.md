# Plan

Two commits after the planning commit; each one builds and passes the tests.

1. **node-port**: dependency bump, Praos2 and Leios block types, transaction
   codecs, regression and genuine block fixtures. The inherited uncommitted
   port is the starting point and is reviewed as new code.
2. **nested-transactions**: the sub-transaction module, its tests with genuine
   nested fixtures, `docs/`, the repository skill, README and CHANGELOG.

A red tree cannot be a commit here (`-Werror`, and the constitution asks for
bisect-safe commits), so RED evidence is kept as receipts outside the tree.

Constitution check: read-only (no construction in the library surface; the
existing test block generators stay as they are), closed type families with one
equation per era, no per-era class methods, leaf types from `cardano-ledger`,
explicit bounds, tests using Dijkstra-only features.

Live boundary: a local 11.3.0 network. No public network is contacted.
