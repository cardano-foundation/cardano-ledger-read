# Functions

New, all total, all `forall era. IsEra era =>`:

| Function | Type |
|---|---|
| `getEraSubTransactions` | `Tx era -> [SubTx era]` |
| `getEraSubTxId` | `SubTx era -> TxId era` |
| `getEraSubTxHash` | `SubTx era -> ByteString` |
| `getEraSubTxInputs` | `SubTx era -> Inputs era` |
| `getEraSubTxReferenceInputs` | `SubTx era -> ReferenceInputs era` |
| `getEraSubTxOutputs` | `SubTx era -> Outputs era` |
| `getEraSubTxOutputsList` | `SubTx era -> [Output era]` |
| `getEraSubTxValidity` | `SubTx era -> Validity era` |
| `getEraSubTxCertificates` | `SubTx era -> Certificates era` |
| `getEraSubTxWithdrawals` | `SubTx era -> Withdrawals era` |
| `getEraSubTxMint` | `SubTx era -> Mint era` |
| `getEraSubTxMetadata` | `SubTx era -> Metadata era` |

Existing signatures do not change.
