{-# LANGUAGE AllowAmbiguousTypes #-}

{- |
Copyright: © 2026 Cardano Foundation
License: Apache-2.0

Byte regressions for the transaction codec of every era, and the formats
of a Dijkstra transaction.
-}
module Test.Unit.Cardano.Read.Ledger.CodecSpec
    ( spec
    ) where

import Prelude

import Cardano.Ledger.Alonzo.Tx
    ( IsPhase2Valid (..)
    )
import Cardano.Read.Ledger.Eras
    ( Allegra
    , Alonzo
    , Babbage
    , Byron
    , Conway
    , Dijkstra
    , IsEra
    , Mary
    , Shelley
    )
import Cardano.Read.Ledger.Tx.CBOR
    ( TxOutputBytesError (..)
    , TxWithOutputBytes (..)
    , deserializeTx
    , deserializeTxWithOutputBytes
    , serializeTx
    )
import Cardano.Read.Ledger.Tx.ScriptValidity
    ( ScriptValidity (..)
    , ScriptValidityType
    , getEraScriptValidity
    )
import Cardano.Read.Ledger.Tx.Tx
    ( Tx
    )
import Data.ByteString
    ( ByteString
    )
import Data.ByteString qualified as BS
import Data.ByteString.Lazy qualified as BL
import Data.Either
    ( isLeft
    , isRight
    )
import Data.Foldable
    ( for_
    )
import Test.Hspec
    ( Spec
    , describe
    , it
    , shouldBe
    , shouldSatisfy
    )
import Test.Unit.Cardano.Read.Ledger.Fixtures.Dijkstra
import Test.Unit.Cardano.Read.Ledger.Fixtures.Historical
import Test.Unit.Cardano.Read.Ledger.Hex
    ( unhex
    )

spec :: Spec
spec = do
    describe "historical transaction codec" $ do
        describe "Byron" $ rawBytesComeBack @Byron byronRaw
        describe "Shelley" $ rawBytesComeBack @Shelley shelleyRaw
        describe "Allegra" $ rawBytesComeBack @Allegra allegraRaw
        describe "Mary" $ do
            rawBytesComeBack @Mary maryRaw
            describe "with a long output address"
                $ rawBytesComeBack @Mary maryRawLongOutput
        describe "Alonzo" $ do
            rawBytesComeBack @Alonzo alonzoRaw
            validityFlag @Alonzo alonzoRaw alonzoInvalidRaw alonzoThreeItemRaw
        describe "Babbage" $ do
            rawBytesComeBack @Babbage babbageRaw
            validityFlag @Babbage
                babbageRaw
                babbageInvalidRaw
                babbageThreeItemRaw
        describe "Conway" $ do
            rawBytesComeBack @Conway conwayRaw
            validityFlag @Conway conwayRaw conwayInvalidRaw conwayThreeItemRaw
            it "writes a definite outer array for an indefinite one" $ do
                raw <- unhex conwayRaw
                let indefinite =
                        BS.cons 0x9f (BS.drop 1 raw) <> BS.pack [0xff]
                reserialize @Conway indefinite `shouldBe` Right raw

    describe "dijkstra codec" $ do
        let inBlock =
                [ ("without auxiliary data", nestedBlockTx)
                , ("with auxiliary data", metadataBlockTx)
                ]
        for_ inBlock $ \(label, fixture) -> do
            describe label $ do
                it "writes back block format bytes" $ do
                    valid <- unhex fixture
                    reserialize @Dijkstra valid `shouldBe` Right valid
                it "writes back block format bytes of a failed transaction" $ do
                    valid <- unhex fixture
                    let invalid = withInvalidFlag valid
                    reserialize @Dijkstra invalid `shouldBe` Right invalid
                    validity invalid `shouldBe` Right Phase2Invalid
                    validity valid `shouldBe` Right Phase2Valid
                it "writes back an indefinite-length outer array" $ do
                    valid <- unhex fixture
                    let indefinite =
                            BS.cons 0x9f (BS.drop 1 valid) <> BS.pack [0xff]
                    reserialize @Dijkstra indefinite `shouldBe` Right indefinite

        let mempool =
                [ ("mempool format", parentCliTx, nestedBlockTx)
                , ("legacy mempool format", parentLegacyTrue, nestedBlockTx)
                ,
                    ( "mempool format with auxiliary data"
                    , metadataCliTx
                    , metadataBlockTx
                    )
                ,
                    ( "legacy mempool format with auxiliary data"
                    , metadataLegacyTrue
                    , metadataBlockTx
                    )
                ]
        for_ mempool $ \(label, input, block) ->
            it ("reads the " <> label <> " as valid, writes the block format")
                $ do
                    submitted <- unhex input
                    stored <- unhex block
                    reserialize @Dijkstra submitted `shouldBe` Right stored
                    validity submitted `shouldBe` Right Phase2Valid

        it "refuses the legacy format carrying a false flag"
            $ for_ [parentLegacyFalse, metadataLegacyFalse]
            $ \fixture -> do
                bytes <- unhex fixture
                reserialize @Dijkstra bytes `shouldSatisfy` isLeft

        it "refuses truncation and trailing bytes"
            $ for_ [nestedBlockTx, parentCliTx, parentLegacyTrue]
            $ \fixture -> do
                bytes <- unhex fixture
                reserialize @Dijkstra bytes `shouldSatisfy` isRight
                reserialize @Dijkstra (BS.dropEnd 1 bytes)
                    `shouldSatisfy` isLeft
                reserialize @Dijkstra (bytes <> BS.pack [0x00])
                    `shouldSatisfy` isLeft

        it "refuses two items and five items" $ do
            parent <- unhex parentCliTx
            stored <- unhex nestedBlockTx
            reserialize @Dijkstra parent `shouldSatisfy` isRight
            reserialize @Dijkstra stored `shouldSatisfy` isRight
            let twoItems = BS.cons 0x82 (BS.drop 1 (BS.dropEnd 1 parent))
                fiveItems =
                    BS.cons 0x85 (BS.drop 1 stored) <> BS.pack [0xf6]
            reserialize @Dijkstra twoItems `shouldSatisfy` isLeft
            reserialize @Dijkstra fiveItems `shouldSatisfy` isLeft

    describe "deserializeTxWithOutputBytes of a nested Dijkstra parent" $ do
        let formats =
                [ ("block format", unhex nestedBlockTx)
                ,
                    ( "block format of a failed parent"
                    , withInvalidFlag <$> unhex nestedBlockTx
                    )
                , ("mempool format", unhex parentCliTx)
                , ("legacy mempool format", unhex parentLegacyTrue)
                ]
        for_ formats $ \(label, load) ->
            it ("returns the parent's outputs only, from the " <> label) $ do
                bytes <- load
                expected <- traverse unhex parentOutputSlices
                outputBytes bytes `shouldBe` Right expected

        it "returns no outputs when only a child pays" $ do
            bytes <- unhex noOutputsParentCliTx
            outputBytes bytes `shouldBe` Right []

        it "refuses what the ledger refuses" $ do
            bytes <- unhex parentLegacyFalse
            outputBytes bytes `shouldBe` Left InvalidTransaction

        it "refuses trailing bytes"
            $ for_ formats
            $ \(_, load) -> do
                bytes <- load
                outputBytes (bytes <> BS.pack [0x00])
                    `shouldBe` Left InvalidTransaction

reserialize
    :: forall era. IsEra era => ByteString -> Either String ByteString
reserialize bytes =
    case deserializeTx (BL.fromStrict bytes) of
        Left err -> Left (show err)
        Right (tx :: Tx era) -> Right (BL.toStrict (serializeTx tx))

validity :: ByteString -> Either String IsPhase2Valid
validity bytes =
    case deserializeTx @Dijkstra (BL.fromStrict bytes) of
        Left err -> Left (show err)
        Right tx -> Right (flagOf tx)

flagOf
    :: (IsEra era, ScriptValidityType era ~ IsPhase2Valid)
    => Tx era
    -> IsPhase2Valid
flagOf tx = case getEraScriptValidity tx of
    ScriptValidity v -> v

outputBytes :: ByteString -> Either TxOutputBytesError [ByteString]
outputBytes bytes =
    fmap (BL.toStrict . snd) . outputsWithBytes
        <$> deserializeTxWithOutputBytes @Dijkstra (BL.fromStrict bytes)

-- | Edit the trailing validity flag of a block format transaction.
withInvalidFlag :: ByteString -> ByteString
withInvalidFlag bytes = BS.dropEnd 1 bytes <> BS.pack [0xf4]

rawBytesComeBack :: forall era. IsEra era => ByteString -> Spec
rawBytesComeBack fixture = do
    it "writes back the raw fixture bytes" $ do
        raw <- unhex fixture
        reserialize @era raw `shouldBe` Right raw
    it "refuses trailing bytes" $ do
        raw <- unhex fixture
        reserialize @era (raw <> BS.pack [0x00]) `shouldSatisfy` isLeft

validityFlag
    :: forall era
     . (IsEra era, ScriptValidityType era ~ IsPhase2Valid)
    => ByteString
    -> ByteString
    -> ByteString
    -> Spec
validityFlag raw invalid threeItems = do
    it "keeps a false validity flag" $ do
        bytes <- unhex invalid
        reserialize @era bytes `shouldBe` Right bytes
    it "reads three items as valid and writes four" $ do
        three <- unhex threeItems
        four <- unhex raw
        reserialize @era three `shouldBe` Right four
    it "reports the flag it read" $ do
        flag raw >>= (`shouldBe` Right Phase2Valid)
        flag invalid >>= (`shouldBe` Right Phase2Invalid)
        flag threeItems >>= (`shouldBe` Right Phase2Valid)
  where
    flag :: ByteString -> IO (Either String IsPhase2Valid)
    flag fixture = do
        bytes <- unhex fixture
        pure $ case deserializeTx (BL.fromStrict bytes) of
            Left err -> Left (show err)
            Right (tx :: Tx era) -> Right (flagOf tx)
