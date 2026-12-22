{- |
Copyright: © 2020-2022 IOHK, 2024 Cardano Foundation
License: Apache-2.0

Block generation for Praos eras (Babbage, Conway).
-}
module Cardano.Read.Ledger.Block.Gen.Babbage
    ( mkBabbageBlock
    , mkDijkstraBlock
    ) where

import Cardano.Ledger.Block (BlockHeaderVersionInfo (..))
import Cardano.Read.Ledger.Eras (Dijkstra)
import Data.Maybe.Strict (StrictMaybe (..))
import Data.Proxy (Proxy (..))
import Prelude

import Cardano.Crypto.DSIGN
    ( DSIGNAlgorithm (..)
    )
import Cardano.Crypto.Hash
    ( ByteString
    )
import Cardano.Crypto.VRF
    ( CertifiedVRF (CertifiedVRF)
    , VRFAlgorithm (..)
    )
import Cardano.Ledger.BaseTypes
    ( ProtVer (..)
    )
import Cardano.Ledger.Binary
    ( Version
    , getVersion32
    )
import Cardano.Ledger.Keys
    ( VKey (..)
    )
import Cardano.Protocol.Crypto
    ( StandardCrypto
    )
import Cardano.Protocol.Leios.BlockHeader qualified as Leios
import Cardano.Protocol.Praos.BlockHeader
    ( Header (..)
    , HeaderBody (..)
    )
import Cardano.Protocol.TPraos.BlockHeader
    ( PrevHash (..)
    )
import Cardano.Read.Ledger.Block.BlockNo
    ( BlockNo (..)
    )
import Cardano.Read.Ledger.Block.Gen.BlockParameters
    ( BlockParameters (..)
    )
import Cardano.Read.Ledger.Block.Gen.Shelley
    ( HeaderEra
    , bodyHash
    , hashHeader
    , mkAnyAfterShelleyBlock
    , mkKeyDSIGN'
    , mkKeyVRF'
    , mkSignedKES
    , oCertamente
    )
import Cardano.Read.Ledger.Block.SlotNo
    ( SlotNo (..)
    )
import Cardano.Read.Ledger.Tx.Tx
    ( TxT
    )
import Ouroboros.Consensus.Protocol.Praos
    ( Praos
    )
import Ouroboros.Consensus.Protocol.Praos2 (Praos2)

import Cardano.Ledger.Core qualified as L
import Cardano.Ledger.Slot qualified as L
import Ouroboros.Consensus.Shelley.Ledger qualified as O

-- | Construct a block for a Praos era (Babbage, Conway).
mkBabbageBlock
    :: ( L.EraBlockBody era
       , HeaderEra era ~ Header StandardCrypto
       , TxT cardano_era ~ L.Tx L.TopTx era
       )
    => Version
    -> BlockParameters cardano_era
    -> O.ShelleyBlock (Praos StandardCrypto) era
mkBabbageBlock v BlockParameters{blockNumber, slotNumber, txs} =
    mkAnyAfterShelleyBlock txs $ babbageHeader v slotNumber' blockNumber'
  where
    slotNumber' = L.SlotNo $ fromIntegral $ unSlotNo slotNumber
    blockNumber' = L.BlockNo $ fromIntegral $ unBlockNo blockNumber

babbageHeader
    :: Version
    -> L.SlotNo
    -> L.BlockNo
    -> Header StandardCrypto
babbageHeader v slotNumber blockNumber =
    Header <*> mkSignedKES $ babbageBody v slotNumber blockNumber

babbageBody
    :: Version -> L.SlotNo -> L.BlockNo -> HeaderBody StandardCrypto
babbageBody v slotNumber blockNumber =
    HeaderBody
        { hbBlockNo = blockNumber
        , hbSlotNo = slotNumber
        , hbPrev = BlockHash hashHeader
        , hbVk = VKey $ deriveVerKeyDSIGN mkKeyDSIGN'
        , hbVrfVk = deriveVerKeyVRF mkKeyVRF'
        , hbVrfRes =
            uncurry CertifiedVRF
                $ evalVRF () ("" :: ByteString) mkKeyVRF'
        , hbBodySize = 42
        , hbBodyHash = bodyHash
        , hbOCert = oCertamente
        , hbProtVer = ProtVer v 0
        }

-- | An ordinary Dijkstra block without an endorser announcement or certificate.
mkDijkstraBlock
    :: Version
    -> BlockParameters Dijkstra
    -> O.ShelleyBlock (Praos2 StandardCrypto) Dijkstra
mkDijkstraBlock v BlockParameters{blockNumber, slotNumber, txs} =
    mkAnyAfterShelleyBlock txs (Leios.Header body (mkSignedKES body))
  where
    slot = L.SlotNo $ fromIntegral $ unSlotNo slotNumber
    height = L.BlockNo $ fromIntegral $ unBlockNo blockNumber
    base = babbageBody v slot height
    body =
        Leios.mkHeaderBody (Proxy @Dijkstra)
            $ Leios.HeaderBodyRaw
                { Leios.hbrBlockNo = height
                , Leios.hbrSlotNo = slot
                , Leios.hbrPrev = hbPrev base
                , Leios.hbrVk = hbVk base
                , Leios.hbrVrfVk = hbVrfVk base
                , Leios.hbrVrfRes = hbVrfRes base
                , Leios.hbrBodySize = hbBodySize base
                , Leios.hbrBodyHash = hbBodyHash base
                , Leios.hbrOCert = hbOCert base
                , Leios.hbrVersionInfo = BlockHeaderVersionInfo (getVersion32 v) 0
                , Leios.hbrBlockBodyContainsLeiosCert = False
                , Leios.hbrEbReferencesAnnouncement = SNothing
                }
