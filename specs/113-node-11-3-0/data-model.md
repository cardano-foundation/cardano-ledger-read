# Data

- `SubTxT era`: closed type family. Uninhabited type before Dijkstra; the
  ledger's sub-level transaction in Dijkstra.
- `SubTx era`: newtype over `SubTxT era`, distinct from `Tx era`, with `Eq` and
  `Show`. The constructor is exported so ledger lenses remain usable.
- Children are a list in body order. Uniqueness of IDs is the ledger decoder's
  guarantee.
