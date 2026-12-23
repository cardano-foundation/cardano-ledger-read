# Modules

- `Cardano.Read.Ledger.Tx.CBOR` owns which wire format each era reads and
  writes. No other module learns about formats.
- `Cardano.Read.Ledger.Tx.SubTransactions` (new) owns the sub-transaction type
  and all its projections. It depends on the existing component modules for
  their wrapper types; none of them depends on it.
- `Cardano.Read.Ledger.Block.*` own the Dijkstra block and header types.
- `Cardano.Read.Ledger.Block.Txs` is unchanged: top-level transactions only.
