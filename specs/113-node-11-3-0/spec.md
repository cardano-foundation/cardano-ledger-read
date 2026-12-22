# Spec: node 11.3.0 port and Dijkstra sub-transactions

Base: `640baf492aa7b312d12dd535c358a29c2cecb99b`. Target: cardano-node 11.3.0
(prerelease), cardano-ledger `3fba378154`, ouroboros-consensus `11b9ebb28d`.

## User stories

- A reader following a node across the Conway to Dijkstra transition keeps
  decoding blocks, headers and transactions.
- A receive-only wallet finds a payment made by a sub-transaction, with the
  output reference the ledger uses: the ID of the sub-transaction body and the
  output index within that body.
- A consumer that stored transaction CBOR reads it back in every era.

## Upstream facts this rests on

| Fact | Source |
|---|---|
| Shelley to Conway: the transaction codec now lives on `MempoolTx`, bytes unchanged | `eras/*/impl/src/**/Tx.hs`, instances `EncCBOR (MempoolTx …)` |
| Dijkstra block format is `[body, wits, aux/nil, is_valid]`; it is what `Tx TopTx DijkstraEra` memoizes and encodes | `Dijkstra/Tx.hs`, "Serialisation and hashing" |
| Dijkstra mempool format is `[body, wits, aux/nil]`; the legacy `[body, wits, true, aux/nil]` is accepted; `false` there is refused | `decodeDijkstraTopTxInMempool` |
| Sub-transactions are body field 23, an ordered map keyed by body ID, duplicates refused, never nested further | `Dijkstra/TxBody.hs` |
| A sub-transaction has no fee, no collateral and no validity flag. The parent's flag decides whether its effects apply | `Rules/Ledger.hs`, `Rules/SubUtxo.hs` |
| `OMap.toMap` sorts by ID; `OMap.toStrictSeq` keeps ledger order | `cardano-data` `Data/OMap/Strict.hs` |
| Dijkstra blocks use `Praos2` and the Leios header. ChainSync puts a certified endorser block's transactions into the body of the certifying block it delivers | `ChainSync/Server.hs` `inlineCertifiedEbTxs` |

## Requirements

- **dependencies-match-node**: index-states, the CHaP revision and every
  `cardano*`, `ouroboros*` and `plutus*` package version are those node 11.3.0
  resolves. Other packages may differ, since the node uses another compiler.
  Every ledger dependency stays bounded, and no package resolves to a lower
  version than on the base.
- **historical-codec-preserved**: in Byron to Conway, `serializeTx` and
  `deserializeTx` accept and produce the same bytes as on the base, including
  transactions whose validity flag is false. A three-item Alonzo to Conway
  transaction is still read as valid and written with four items.
- **dijkstra-codec-lossless**: `serializeTx` emits the ledger's stored block
  format, so bytes read in block format come back unchanged and a false
  validity flag survives. `deserializeTx` also reads both mempool formats, as
  valid transactions. The refused legacy `false` stays refused.
- **output-bytes-preserved**: `deserializeTxWithOutputBytes` keeps its contract
  in every era and in every accepted Dijkstra format. With sub-transactions
  present it returns the parent's outputs only.
- **dijkstra-blocks-readable**: a block produced by a real 11.3.0 node decodes
  through `fromConsensusBlock` and yields its slot, height, hash, previous hash
  and transactions. A certifying block delivered with inlined transactions
  yields each of them once. Its body no longer matches the body hash in its
  header; the library does not check that hash and the documentation says so.
- **children-in-ledger-order**: sub-transactions are returned in the order of
  the parent body, not sorted by ID. Eras before Dijkstra have none.
- **children-are-not-top-level**: a sub-transaction has its own type; it cannot
  be passed where a `Tx` is expected. `getEraTransactions` returns top-level
  transactions only, and every existing accessor returns the parent's own
  top-level fields, with nothing from its children. The parent's ID is the hash
  of its body, which includes the children but not the parent's witnesses,
  auxiliary data or validity flag. Its bytes are those of the whole transaction.
- **child-identity**: each child reports the ID of its own body, distinct from
  the parent and its siblings, equal to the ledger's key.
- **child-projections**: inputs, reference inputs, outputs, validity interval,
  certificates, withdrawals, mint and metadata of a child are readable with the
  same component types as the top level, each from its own child.
- **validity-belongs-to-the-parent**: documentation and a test state that a
  phase-two failure is recorded on the parent only; children of a failed parent
  are still returned, and the reader decides not to apply them.
- **total-and-closed**: no new partial function, `error`, wildcard era branch,
  suppressed warning, skipped or pending test, or altered existing assertion.

## Evidence rules

- Dijkstra fixtures come from a real 11.3.0 toolchain (node or cardano-cli
  11.9.0.0). Their provenance is written beside them, with expected IDs and
  output references taken from the CLI or the node, not from this library.
- A fixture derived by editing genuine bytes says so.

## Not in scope

Applying transactions, wallet policy, construction, signing, submission, a
submission codec, and source bytes of sub-transaction outputs.
