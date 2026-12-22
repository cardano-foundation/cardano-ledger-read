{- |
Copyright: © 2026 Cardano Foundation
License: Apache-2.0

Reading Dijkstra blocks as a cardano-node 11.3.0 node serves them.
-}
module Test.Unit.Cardano.Read.Ledger.DijkstraBlockSpec
    ( spec
    ) where

import Prelude

import Cardano.Chain.Slotting
    ( EpochSlots (..)
    )
import Cardano.Ledger.Binary
    ( DecoderError
    )
import Cardano.Ledger.Dijkstra.BlockBody
    ( leiosCertBlockBodyL
    )
import Cardano.Protocol.Leios.BlockHeader qualified as Leios
import Cardano.Protocol.TPraos.BlockHeader
    ( HashHeader (..)
    , PrevHash (..)
    )
import Cardano.Read.Ledger.Block.BHeader
    ( getEraBHeader
    )
import Cardano.Read.Ledger.Block.Block
    ( Block (..)
    , ConsensusBlock
    , fromConsensusBlock
    , toConsensusBlock
    )
import Cardano.Read.Ledger.Block.BlockNo
    ( BlockNo (..)
    , getEraBlockNo
    )
import Cardano.Read.Ledger.Block.HeaderHash
    ( PrevHeaderHash (..)
    , getEraHeaderHash
    , getEraPrevHeaderHash
    , getRawHeaderHash
    )
import Cardano.Read.Ledger.Block.SlotNo
    ( SlotNo (..)
    , getEraSlotNo
    )
import Cardano.Read.Ledger.Block.Txs
    ( getEraTransactions
    )
import Cardano.Read.Ledger.Eras
    ( Dijkstra
    , IsEra
    )
import Cardano.Read.Ledger.Eras.EraValue
    ( applyEraFun
    )
import Cardano.Read.Ledger.Hash
    ( hashToBytes
    )
import Cardano.Read.Ledger.Tx.Hash
    ( getEraTxHash
    )
import Codec.CBOR.Read
    ( deserialiseFromBytes
    )
import Control.Lens
    ( (^.)
    )
import Data.ByteString
    ( ByteString
    )
import Data.ByteString.Lazy qualified as BL
import Data.Maybe.Strict
    ( isSJust
    )
import Ouroboros.Consensus.Byron.Ledger.Config
    ( CodecConfig (..)
    )
import Ouroboros.Consensus.Cardano.Block
    ( CodecConfig (CardanoCodecConfig)
    , HardForkBlock (BlockDijkstra)
    )
import Ouroboros.Consensus.Cardano.Node
    (
    )
import Ouroboros.Consensus.Shelley.Ledger qualified as O
import Ouroboros.Consensus.Shelley.Ledger.SupportsProtocol
    (
    )
import Ouroboros.Consensus.Storage.Serialisation
    ( DecodeDisk (decodeDisk)
    )
import Test.Hspec
    ( Spec
    , describe
    , expectationFailure
    , it
    , shouldBe
    )
import Test.Unit.Cardano.Read.Ledger.Fixtures.Dijkstra
import Test.Unit.Cardano.Read.Ledger.Hex
    ( hex
    , unhex
    )

import Cardano.Ledger.Shelley.API qualified as Shelley

spec :: Spec
spec = describe "genuine Dijkstra block" $ do
    describe "with a nested parent" $ do
        it "yields the node's slot, height and hashes" $ do
            served <- load nestedBlock
            let block = fromConsensusBlock served
            applyEraFun (getEraSlotNo . getEraBHeader) block
                `shouldBe` SlotNo 886
            applyEraFun (getEraBlockNo . getEraBHeader) block
                `shouldBe` BlockNo 84
            applyEraFun headerHashHex block `shouldBe` nestedBlockHash
            withDijkstra served $ \dijkstra ->
                prevHashHex dijkstra `shouldBe` Just nestedBlockPrevHash

        it "lists the parent, and only the parent" $ do
            served <- load nestedBlock
            applyEraFun txIds (fromConsensusBlock served)
                `shouldBe` [parentId]

        it "comes back unchanged through toConsensusBlock" $ do
            served <- load nestedBlock
            applyEraFun toConsensusBlock (fromConsensusBlock served)
                `shouldBe` served

    describe "certifying, delivered with inlined transactions" $ do
        it "carries a Leios certificate" $ do
            served <- load certifyingBlock
            withDijkstra served $ \(Block block) -> do
                let O.ShelleyBlock (Shelley.Block header body) _ = block
                    Leios.Header headerBody _ = header
                Leios.hbBlockBodyContainsLeiosCert headerBody
                    `shouldBe` True
                isSJust (body ^. leiosCertBlockBodyL) `shouldBe` True

        it "yields the node's slot, height and hashes" $ do
            served <- load certifyingBlock
            let block = fromConsensusBlock served
            applyEraFun (getEraSlotNo . getEraBHeader) block
                `shouldBe` SlotNo 1209
            applyEraFun (getEraBlockNo . getEraBHeader) block
                `shouldBe` BlockNo 110
            applyEraFun headerHashHex block `shouldBe` certifyingBlockHash
            withDijkstra served $ \dijkstra ->
                prevHashHex dijkstra
                    `shouldBe` Just certifyingBlockPrevHash

        it "yields each inlined transaction once, in order" $ do
            served <- load certifyingBlock
            applyEraFun txIds (fromConsensusBlock served)
                `shouldBe` certifyingBlockTxIds

        it "comes back unchanged through toConsensusBlock" $ do
            served <- load certifyingBlock
            applyEraFun toConsensusBlock (fromConsensusBlock served)
                `shouldBe` served

headerHashHex :: forall era. IsEra era => Block era -> ByteString
headerHashHex =
    hex . hashToBytes . getRawHeaderHash . getEraHeaderHash

prevHashHex :: Block Dijkstra -> Maybe ByteString
prevHashHex block = case getEraPrevHeaderHash block of
    PrevHeaderHash GenesisHash -> Nothing
    PrevHeaderHash (BlockHash (HashHeader h)) ->
        Just (hex (hashToBytes h))

txIds :: forall era. IsEra era => Block era -> [ByteString]
txIds = map (hex . getEraTxHash) . getEraTransactions

-- | Decode the bytes node-to-client ChainSync carries for one block.
load :: ByteString -> IO ConsensusBlock
load fixture = do
    bytes <- BL.fromStrict <$> unhex fixture
    case deserialiseFromBytes (decodeDisk codecConfig) bytes of
        Left err -> fail (show err)
        Right
            (rest, build :: BL.ByteString -> Either DecoderError ConsensusBlock)
                | BL.null rest -> either (fail . show) pure (build bytes)
                | otherwise -> fail "trailing bytes after the block"
  where
    codecConfig :: CodecConfig ConsensusBlock
    codecConfig =
        CardanoCodecConfig
            (ByronCodecConfig (EpochSlots 21600))
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig
            O.ShelleyCodecConfig

withDijkstra
    :: ConsensusBlock -> (Block Dijkstra -> IO ()) -> IO ()
withDijkstra served action = case served of
    BlockDijkstra block -> action (Block block)
    other ->
        expectationFailure ("not a Dijkstra block: " <> take 40 (show other))
