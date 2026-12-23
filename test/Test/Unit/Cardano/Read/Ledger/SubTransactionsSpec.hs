{- |
Copyright: © 2026 Cardano Foundation
License: Apache-2.0

Reading the sub-transactions of a Dijkstra transaction.
-}
module Test.Unit.Cardano.Read.Ledger.SubTransactionsSpec
    ( spec
    ) where

import Prelude

import Cardano.Crypto.Hash.Class
    ( hashToBytes
    )
import Cardano.Ledger.Address
    ( serialiseAccountAddress
    , serialiseAddr
    )
import Cardano.Ledger.Allegra.Scripts
    ( ValidityInterval (..)
    )
import Cardano.Ledger.Alonzo.Tx
    ( IsPhase2Valid (..)
    )
import Cardano.Ledger.BaseTypes
    ( SlotNo (..)
    , StrictMaybe (..)
    , TxIx (..)
    )
import Cardano.Ledger.Coin
    ( Coin (..)
    )
import Cardano.Ledger.Conway.TxCert
    ( pattern RegDepositTxCert
    )
import Cardano.Ledger.Core
    ( addrTxOutL
    , addrTxWitsL
    , metadataTxAuxDataL
    , scriptTxWitsL
    , valueTxOutL
    )
import Cardano.Ledger.Credential
    ( Credential (..)
    )
import Cardano.Ledger.Hashes
    ( KeyHash (..)
    , ScriptHash (..)
    , extractHash
    )
import Cardano.Ledger.Mary.Value
    ( MaryValue (..)
    , MultiAsset (..)
    , PolicyID (..)
    , assetNameToByteString
    )
import Cardano.Ledger.Metadata
    ( Metadatum (..)
    )
import Cardano.Ledger.TxIn qualified as Ledger
import Cardano.Read.Ledger.Eras
    ( Dijkstra
    , Era (..)
    , IsEra
    )
import Cardano.Read.Ledger.Eras.EraValue
    ( EraValue (..)
    , knownEras
    )
import Cardano.Read.Ledger.Tx.CBOR
    ( deserializeTx
    )
import Cardano.Read.Ledger.Tx.Certificates
    ( Certificates (..)
    , getEraCertificates
    )
import Cardano.Read.Ledger.Tx.CollateralInputs
    ( CollateralInputs (..)
    , getEraCollateralInputs
    )
import Cardano.Read.Ledger.Tx.CollateralOutputs
    ( CollateralOutputs (..)
    , getEraCollateralOutputs
    )
import Cardano.Read.Ledger.Tx.ExtraSigs
    ( ExtraSigs (..)
    , getEraExtraSigs
    )
import Cardano.Read.Ledger.Tx.Fee
    ( Fee (..)
    , getEraFee
    )
import Cardano.Read.Ledger.Tx.Hash
    ( getEraTxHash
    )
import Cardano.Read.Ledger.Tx.Inputs
    ( Inputs (..)
    , getEraInputs
    )
import Cardano.Read.Ledger.Tx.Integrity
    ( Integrity (..)
    , getEraIntegrity
    )
import Cardano.Read.Ledger.Tx.Metadata
    ( Metadata (..)
    , getEraMetadata
    )
import Cardano.Read.Ledger.Tx.Mint
    ( Mint (..)
    , getEraMint
    )
import Cardano.Read.Ledger.Tx.Output
    ( Output (..)
    )
import Cardano.Read.Ledger.Tx.Outputs
    ( Outputs (..)
    , getEraOutputs
    , getEraOutputsList
    )
import Cardano.Read.Ledger.Tx.ReferenceInputs
    ( ReferenceInputs (..)
    , getEraReferenceInputs
    )
import Cardano.Read.Ledger.Tx.ScriptValidity
    ( ScriptValidity (..)
    , getEraScriptValidity
    )
import Cardano.Read.Ledger.Tx.SubTransactions
    ( SubTx
    , getEraSubTransactions
    , getEraSubTxCertificates
    , getEraSubTxHash
    , getEraSubTxId
    , getEraSubTxInputs
    , getEraSubTxMetadata
    , getEraSubTxMint
    , getEraSubTxOutputs
    , getEraSubTxOutputsList
    , getEraSubTxReferenceInputs
    , getEraSubTxValidity
    , getEraSubTxWithdrawals
    )
import Cardano.Read.Ledger.Tx.Tx
    ( Tx
    )
import Cardano.Read.Ledger.Tx.TxId
    ( TxId (..)
    , getEraTxId
    )
import Cardano.Read.Ledger.Tx.Validity
    ( Validity (..)
    , getEraValidity
    )
import Cardano.Read.Ledger.Tx.Withdrawals
    ( Withdrawals (..)
    , getEraWithdrawals
    )
import Cardano.Read.Ledger.Tx.Witnesses
    ( Witnesses (..)
    , getEraWitnesses
    )
import Control.Lens
    ( (^.)
    )
import Data.ByteString
    ( ByteString
    )
import Data.ByteString qualified as BS
import Data.ByteString.Lazy qualified as BL
import Data.Either
    ( isLeft
    )
import Data.Foldable
    ( toList
    )
import Data.List
    ( nub
    )
import Data.Map.Strict qualified as Map
import Data.Set qualified as Set
import Numeric.Natural
    ( Natural
    )
import Test.Hspec
    ( Spec
    , describe
    , it
    , shouldBe
    , shouldNotBe
    , shouldSatisfy
    )
import Test.Unit.Cardano.Read.Ledger.Fixtures.Dijkstra
import Test.Unit.Cardano.Read.Ledger.Fixtures.Historical
import Test.Unit.Cardano.Read.Ledger.Fixtures.Nested
import Test.Unit.Cardano.Read.Ledger.Hex
    ( hex
    , unhex
    )

spec :: Spec
spec = describe "sub-transactions" $ do
    describe "presence and order" $ do
        it "returns the children in body order, not in ID order" $ do
            (_, rich, plain) <- nested
            map childId [rich, plain] `shouldBe` [richId, plainId]
            (plainId < richId) `shouldBe` True

        it "returns none for a childless Dijkstra transaction" $ do
            tx <- load @Dijkstra metadataBlockTx
            length (getEraSubTransactions tx) `shouldBe` 0

        it "returns none in every known era for a childless transaction"
            $ do
                length knownEras `shouldBe` 8
                counts <- traverse countChildless knownEras
                counts `shouldBe` replicate 8 0

    describe "identity" $ do
        it "gives each child the ID the CLI gives it" $ do
            (parent, rich, plain) <- nested
            map childId [rich, plain] `shouldBe` [richId, plainId]
            map (hex . txIdBytes . getEraSubTxId) [rich, plain]
                `shouldBe` [richId, plainId]
            richId `shouldNotBe` plainId
            let ids = [richId, plainId, hex (getEraTxHash parent)]
            nub ids `shouldBe` ids
            hex (getEraTxHash parent) `shouldBe` parentId
            hex (txIdBytes (getEraTxId parent)) `shouldBe` parentId

        it "references outputs as the node's UTxO does" $ do
            (_, rich, plain) <- nested
            let outputReferences child =
                    zip
                        [(childId child, ix) | ix <- [0 :: Int ..]]
                        (map renderOutput (getEraSubTxOutputsList child))
            outputReferences rich
                `shouldBe` [ ((richId, 0), richFirst)
                           , ((richId, 1), richSecond)
                           ]
            outputReferences plain
                `shouldBe` [((plainId, 0), (plainAddress, 4000000, []))]

        it "refuses a parent that repeats a child" $ do
            bytes <- unhex repeatedChildTx
            deserializeTx @Dijkstra (BL.fromStrict bytes)
                `shouldSatisfy` isLeft

    describe "the parent keeps its own components" $ do
        it "returns the parent's inputs and outputs only" $ do
            (parent, _, _) <- nested
            let Inputs inputs = getEraInputs parent
                Outputs outputs = getEraOutputs parent
            references inputs `shouldBe` [(genesisId, parentIn)]
            map (renderOutput . Output) (toList outputs)
                `shouldBe` map renderOutput (getEraOutputsList parent)
            map (address . renderOutput) (getEraOutputsList parent)
                `shouldBe` [parentAddress, changeAddress]
            map (lovelace . renderOutput) (take 1 $ getEraOutputsList parent)
                `shouldBe` [5000000]

        it "takes nothing else from its children" $ do
            (parent, _, _) <- nested
            let ReferenceInputs referenced = getEraReferenceInputs parent
                Validity validity = getEraValidity parent
                Certificates certificates = getEraCertificates parent
                Withdrawals withdrawals = getEraWithdrawals parent
                Mint mint = getEraMint parent
                Metadata metadata = getEraMetadata parent
                Fee fee = getEraFee parent
                CollateralInputs collateral = getEraCollateralInputs parent
                CollateralOutputs collateralReturn =
                    getEraCollateralOutputs parent
                ExtraSigs signers = getEraExtraSigs parent
                Witnesses witnesses = getEraWitnesses parent
                Integrity integrity = getEraIntegrity parent
            references referenced `shouldBe` []
            validity `shouldBe` ValidityInterval SNothing SNothing
            toList certificates `shouldBe` []
            Map.toList withdrawals `shouldBe` []
            mint `shouldBe` MultiAsset mempty
            metadata `shouldBe` SNothing
            fee `shouldBe` Coin 1357
            references collateral `shouldBe` []
            collateralReturn `shouldBe` SNothing
            Set.toList signers `shouldBe` []
            integrity `shouldBe` SNothing
            -- The parent is signed once and carries no script; its first
            -- child carries the minting script.
            Set.size (witnesses ^. addrTxWitsL) `shouldBe` 1
            Map.size (witnesses ^. scriptTxWitsL) `shouldBe` 0

    describe "components of each child" $ do
        it "reads inputs and reference inputs" $ do
            (_, rich, plain) <- nested
            childInputs rich `shouldBe` [(genesisId, richIn)]
            childInputs plain `shouldBe` [(genesisId, plainIn)]
            childReferences rich `shouldBe` [(genesisId, referenceIn)]
            childReferences plain `shouldBe` []

        it "reads outputs" $ do
            (_, rich, plain) <- nested
            let outputs child =
                    let Outputs os = getEraSubTxOutputs child
                    in  map (renderOutput . Output) (toList os)
            outputs rich `shouldBe` [richFirst, richSecond]
            outputs plain `shouldBe` [(plainAddress, 4000000, [])]

        it "reads the validity interval" $ do
            (_, rich, plain) <- nested
            let interval child =
                    let Validity v = getEraSubTxValidity child in v
            interval rich
                `shouldBe` ValidityInterval
                    (SJust (SlotNo 1))
                    (SJust (SlotNo 500000))
            interval plain `shouldBe` ValidityInterval SNothing SNothing

        it "reads certificates" $ do
            (_, rich, plain) <- nested
            let certificates child =
                    let Certificates cs = getEraSubTxCertificates child
                    in  toList cs
                registrations child =
                    [ (hex (hashToBytes h), deposit)
                    | RegDepositTxCert
                        (KeyHashObj (KeyHash h))
                        (Coin deposit) <-
                        certificates child
                    ]
            registrations rich `shouldBe` [(newStakeKeyHash, 400000)]
            length (certificates rich) `shouldBe` 1
            length (certificates plain) `shouldBe` 0

        it "reads withdrawals" $ do
            (_, rich, plain) <- nested
            let withdrawals child =
                    let Withdrawals w = getEraSubTxWithdrawals child
                    in  [ (hex (serialiseAccountAddress account), amount)
                        | (account, Coin amount) <- Map.toList w
                        ]
            withdrawals rich `shouldBe` [("e0" <> stakeKeyHash, 0)]
            withdrawals plain `shouldBe` []

        it "reads the mint" $ do
            (_, rich, plain) <- nested
            let minted child =
                    let Mint m = getEraSubTxMint child
                    in  renderAssets m
            minted rich `shouldBe` [(policyId, "child", 7)]
            minted plain `shouldBe` []

        it "reads metadata" $ do
            (_, rich, plain) <- nested
            let labels child =
                    let Metadata m = getEraSubTxMetadata child
                    in  fmap (Map.toList . (^. metadataTxAuxDataL)) m
            labels rich
                `shouldBe` SJust
                    [(1337, Map [(S "who", S "rich child")])]
            labels plain `shouldBe` SNothing

    describe "a parent that failed phase two"
        $ it "is reported invalid and still returns its children"
        $ do
            (valid, rich, plain) <- nested
            bytes <- unhex nestedBlockTx
            failed <-
                decode @Dijkstra (BS.dropEnd 1 bytes <> BS.pack [0xf4])
            let flag tx = case getEraScriptValidity tx of
                    ScriptValidity v -> v
            flag valid `shouldBe` Phase2Valid
            flag failed `shouldBe` Phase2Invalid
            getEraSubTransactions failed `shouldBe` [rich, plain]
  where
    richFirst = (richAddress, 3000000, [(policyId, "child", 7)])
    richSecond = (richAddress, 2000000, [])

nested :: IO (Tx Dijkstra, SubTx Dijkstra, SubTx Dijkstra)
nested = do
    parent <- load nestedBlockTx
    case getEraSubTransactions parent of
        [rich, plain] -> pure (parent, rich, plain)
        children ->
            fail ("expected two children, got " <> show (length children))

load :: forall era. IsEra era => ByteString -> IO (Tx era)
load fixture = unhex fixture >>= decode

decode :: forall era. IsEra era => ByteString -> IO (Tx era)
decode =
    either (fail . show) pure . deserializeTx . BL.fromStrict

countChildless :: EraValue Era -> IO Int
countChildless (EraValue (era :: Era era)) =
    length . getEraSubTransactions <$> load @era (childless era)

-- | A transaction without sub-transactions, for each era.
childless :: Era era -> ByteString
childless = \case
    Byron -> byronRaw
    Shelley -> shelleyRaw
    Allegra -> allegraRaw
    Mary -> maryRaw
    Alonzo -> alonzoRaw
    Babbage -> babbageRaw
    Conway -> conwayRaw
    Dijkstra -> metadataBlockTx

childId :: SubTx Dijkstra -> ByteString
childId = hex . getEraSubTxHash

txIdBytes :: TxId Dijkstra -> ByteString
txIdBytes (TxId (Ledger.TxId h)) = hashToBytes (extractHash h)

references :: Set.Set Ledger.TxIn -> [(ByteString, Natural)]
references = map reference . Set.toList
  where
    reference (Ledger.TxIn (Ledger.TxId h) (TxIx ix)) =
        (hex (hashToBytes (extractHash h)), fromIntegral ix)

childInputs :: SubTx Dijkstra -> [(ByteString, Natural)]
childInputs child =
    let Inputs is = getEraSubTxInputs child in references is

childReferences :: SubTx Dijkstra -> [(ByteString, Natural)]
childReferences child =
    let ReferenceInputs is = getEraSubTxReferenceInputs child
    in  references is

type Rendered =
    (ByteString, Integer, [(ByteString, ByteString, Integer)])

address :: Rendered -> ByteString
address (a, _, _) = a

lovelace :: Rendered -> Integer
lovelace (_, c, _) = c

renderOutput :: Output Dijkstra -> Rendered
renderOutput (Output out) =
    let MaryValue (Coin coin) assets = out ^. valueTxOutL
    in  ( hex (serialiseAddr (out ^. addrTxOutL))
        , coin
        , renderAssets assets
        )

renderAssets :: MultiAsset -> [(ByteString, ByteString, Integer)]
renderAssets (MultiAsset policies) =
    [ (hex (hashToBytes h), assetNameToByteString name, quantity)
    | (PolicyID (ScriptHash h), assets) <- Map.toList policies
    , (name, quantity) <- Map.toList assets
    ]
