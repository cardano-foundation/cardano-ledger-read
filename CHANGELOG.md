# Changelog

## Unreleased

* The Cardano, Ouroboros and Plutus packages are those of cardano-node
  11.3.0.
* **Breaking, Dijkstra:** blocks use the `Praos2` protocol and the Leios
  header (`BlockT Dijkstra`, `BHeaderT Dijkstra`).
* **Breaking, Dijkstra:** `serializeTx` writes the block format,
  `[body, witnesses, auxiliary data, is_valid]`. `deserializeTx` also
  reads the mempool format and its legacy form.
* New module `Cardano.Read.Ledger.Tx.SubTransactions`: the
  sub-transactions of a Dijkstra transaction, their IDs and components.

## 0.1.0.0

* Initial release
* 34 era-indexed modules for reading Cardano blockchain data
* Supports all eras: Byron, Shelley, Allegra, Mary, Alonzo, Babbage, Conway
