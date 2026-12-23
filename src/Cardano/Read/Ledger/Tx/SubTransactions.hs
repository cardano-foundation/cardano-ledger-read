{-# LANGUAGE UndecidableInstances #-}

{- |
Copyright: © 2026 Cardano Foundation
License: Apache-2.0

Sub-transactions of a Dijkstra transaction.

A Dijkstra transaction body can carry sub-transactions. They are not
top-level transactions: 'SubTx' is a type of its own, the accessors of a
'Tx' return only the transaction's own fields, and
'Cardano.Read.Ledger.Block.Txs.getEraTransactions' lists top-level
transactions only.

A sub-transaction has no fee, no collateral and no validity flag. The
flag of the parent decides whether the effects of its children apply: when
'Cardano.Read.Ledger.Tx.ScriptValidity.getEraScriptValidity' reports the
parent as phase-2 invalid, the children are still returned here and the
reader must not apply them.

A sub-transaction output is referenced by the ID of the sub-transaction
body, 'getEraSubTxId', and the index of the output within that body.

The ID of the parent is the hash of its body. The body holds the
children, so the ID covers them, but not the parent's witnesses or
validity flag. It covers auxiliary data only through the hash of it that
the body holds, when present.

Eras before Dijkstra have no sub-transactions.
-}
module Cardano.Read.Ledger.Tx.SubTransactions
    ( -- * Sub-transaction type
      SubTxT
    , SubTx (..)

      -- * Extraction
    , getEraSubTransactions

      -- * Identity
    , getEraSubTxId
    , getEraSubTxHash

      -- * Components
    , getEraSubTxInputs
    , getEraSubTxReferenceInputs
    , getEraSubTxOutputs
    , getEraSubTxOutputsList
    , getEraSubTxValidity
    , getEraSubTxCertificates
    , getEraSubTxWithdrawals
    , getEraSubTxMint
    , getEraSubTxMetadata
    ) where

import Prelude

import Cardano.Ledger.Address
    ( unWithdrawals
    )
import Cardano.Ledger.Allegra.TxBody
    ( vldtTxBodyL
    )
import Cardano.Ledger.Api
    ( certsTxBodyL
    )
import Cardano.Ledger.Babbage.TxBody
    ( referenceInputsTxBodyL
    )
import Cardano.Ledger.Core
    ( auxDataTxL
    , bodyTxL
    , inputsTxBodyL
    , outputsTxBodyL
    , txIdTxBody
    , withdrawalsTxBodyL
    )
import Cardano.Ledger.Core qualified as Ledger
import Cardano.Ledger.Dijkstra.TxBody
    ( DijkstraEraTxBody (subTransactionsTxBodyL)
    )
import Cardano.Ledger.Mary.Core
    ( mintTxBodyL
    )
import Cardano.Read.Ledger.Eras
    ( Allegra
    , Alonzo
    , Babbage
    , Byron
    , Conway
    , Dijkstra
    , Era (..)
    , IsEra (..)
    , Mary
    , Shelley
    )
import Cardano.Read.Ledger.Tx.Certificates
    ( Certificates (..)
    )
import Cardano.Read.Ledger.Tx.Eras
    ( onTx
    )
import Cardano.Read.Ledger.Tx.Hash
    ( fromShelleyTxId
    )
import Cardano.Read.Ledger.Tx.Inputs
    ( Inputs (..)
    )
import Cardano.Read.Ledger.Tx.Metadata
    ( Metadata (..)
    )
import Cardano.Read.Ledger.Tx.Mint
    ( Mint (..)
    )
import Cardano.Read.Ledger.Tx.Output
    ( Output (..)
    )
import Cardano.Read.Ledger.Tx.Outputs
    ( Outputs (..)
    )
import Cardano.Read.Ledger.Tx.ReferenceInputs
    ( ReferenceInputs (..)
    )
import Cardano.Read.Ledger.Tx.Tx
    ( Tx
    )
import Cardano.Read.Ledger.Tx.TxId
    ( TxId (..)
    )
import Cardano.Read.Ledger.Tx.Validity
    ( Validity (..)
    )
import Cardano.Read.Ledger.Tx.Withdrawals
    ( Withdrawals (..)
    )
import Control.Lens
    ( (^.)
    )
import Data.ByteString
    ( ByteString
    )
import Data.Foldable
    ( toList
    )
import Data.OMap.Strict qualified as OMap
import Data.Void
    ( Void
    , absurd
    )

{- |
Era-specific sub-transaction type.

Uninhabited before Dijkstra, the ledger's sub-level transaction in
Dijkstra.
-}
type family SubTxT era where
    SubTxT Byron = Void
    SubTxT Shelley = Void
    SubTxT Allegra = Void
    SubTxT Mary = Void
    SubTxT Alonzo = Void
    SubTxT Babbage = Void
    SubTxT Conway = Void
    SubTxT Dijkstra = Ledger.Tx Ledger.SubTx Dijkstra

-- | Era-indexed sub-transaction wrapper.
newtype SubTx era = SubTx (SubTxT era)

deriving instance Show (SubTxT era) => Show (SubTx era)
deriving instance Eq (SubTxT era) => Eq (SubTx era)

{-# INLINEABLE getEraSubTransactions #-}

{- | The sub-transactions of a transaction, in the order of its body.

The order is the order of the parent body, not the order of the IDs.
-}
getEraSubTransactions
    :: forall era. IsEra era => Tx era -> [SubTx era]
getEraSubTransactions = case theEra @era of
    Byron -> const []
    Shelley -> const []
    Allegra -> const []
    Mary -> const []
    Alonzo -> const []
    Babbage -> const []
    Conway -> const []
    Dijkstra -> onTx $ \tx ->
        fmap SubTx
            . toList
            . OMap.toStrictSeq
            $ tx ^. bodyTxL . subTransactionsTxBodyL

-- | Apply a Dijkstra reading to a sub-transaction of any era.
inDijkstra
    :: forall era a
     . IsEra era
    => ((era ~ Dijkstra) => Ledger.Tx Ledger.SubTx Dijkstra -> a)
    -> SubTx era
    -> a
inDijkstra reading = case theEra :: Era era of
    Byron -> \(SubTx none) -> absurd none
    Shelley -> \(SubTx none) -> absurd none
    Allegra -> \(SubTx none) -> absurd none
    Mary -> \(SubTx none) -> absurd none
    Alonzo -> \(SubTx none) -> absurd none
    Babbage -> \(SubTx none) -> absurd none
    Conway -> \(SubTx none) -> absurd none
    Dijkstra -> \(SubTx tx) -> reading tx

{-# INLINEABLE getEraSubTxId #-}

-- | The ID of the sub-transaction body, the ledger's key for it.
getEraSubTxId
    :: forall era. IsEra era => SubTx era -> TxId era
getEraSubTxId =
    inDijkstra (\tx -> TxId $ txIdTxBody $ tx ^. bodyTxL)

{-# INLINEABLE getEraSubTxHash #-}

-- | The raw bytes of 'getEraSubTxId'.
getEraSubTxHash
    :: forall era. IsEra era => SubTx era -> ByteString
getEraSubTxHash =
    inDijkstra (\tx -> fromShelleyTxId $ txIdTxBody $ tx ^. bodyTxL)

{-# INLINEABLE getEraSubTxInputs #-}

-- | The inputs the sub-transaction spends.
getEraSubTxInputs
    :: forall era. IsEra era => SubTx era -> Inputs era
getEraSubTxInputs =
    inDijkstra (\tx -> Inputs $ tx ^. bodyTxL . inputsTxBodyL)

{-# INLINEABLE getEraSubTxReferenceInputs #-}

-- | The inputs the sub-transaction reads without spending.
getEraSubTxReferenceInputs
    :: forall era. IsEra era => SubTx era -> ReferenceInputs era
getEraSubTxReferenceInputs =
    inDijkstra
        ( \tx ->
            ReferenceInputs $ tx ^. bodyTxL . referenceInputsTxBodyL
        )

{-# INLINEABLE getEraSubTxOutputs #-}

-- | The outputs of the sub-transaction.
getEraSubTxOutputs
    :: forall era. IsEra era => SubTx era -> Outputs era
getEraSubTxOutputs =
    inDijkstra (\tx -> Outputs $ tx ^. bodyTxL . outputsTxBodyL)

{-# INLINEABLE getEraSubTxOutputsList #-}

{- | The outputs of the sub-transaction as a list.

The position of an output in this list is its index in an output reference.
-}
getEraSubTxOutputsList
    :: forall era. IsEra era => SubTx era -> [Output era]
getEraSubTxOutputsList =
    inDijkstra
        (\tx -> fmap Output . toList $ tx ^. bodyTxL . outputsTxBodyL)

{-# INLINEABLE getEraSubTxValidity #-}

-- | The validity interval of the sub-transaction.
getEraSubTxValidity
    :: forall era. IsEra era => SubTx era -> Validity era
getEraSubTxValidity =
    inDijkstra (\tx -> Validity $ tx ^. bodyTxL . vldtTxBodyL)

{-# INLINEABLE getEraSubTxCertificates #-}

-- | The certificates of the sub-transaction.
getEraSubTxCertificates
    :: forall era. IsEra era => SubTx era -> Certificates era
getEraSubTxCertificates =
    inDijkstra (\tx -> Certificates $ tx ^. bodyTxL . certsTxBodyL)

{-# INLINEABLE getEraSubTxWithdrawals #-}

-- | The reward withdrawals of the sub-transaction.
getEraSubTxWithdrawals
    :: forall era. IsEra era => SubTx era -> Withdrawals era
getEraSubTxWithdrawals =
    inDijkstra
        ( \tx ->
            Withdrawals
                $ unWithdrawals
                $ tx ^. bodyTxL . withdrawalsTxBodyL
        )

{-# INLINEABLE getEraSubTxMint #-}

-- | The tokens the sub-transaction mints or burns.
getEraSubTxMint
    :: forall era. IsEra era => SubTx era -> Mint era
getEraSubTxMint =
    inDijkstra (\tx -> Mint $ tx ^. bodyTxL . mintTxBodyL)

{-# INLINEABLE getEraSubTxMetadata #-}

-- | The auxiliary data of the sub-transaction.
getEraSubTxMetadata
    :: forall era. IsEra era => SubTx era -> Metadata era
getEraSubTxMetadata =
    inDijkstra (\tx -> Metadata $ tx ^. auxDataTxL)
