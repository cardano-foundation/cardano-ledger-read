{- |
Module      : Test.Unit.Cardano.Read.Ledger.Fixtures.Nested
Copyright   : © 2026 Cardano Foundation
License     : Apache-2.0

Expected values for the nested transaction of
"Test.Unit.Cardano.Read.Ledger.Fixtures.Dijkstra". They are the values
given to and returned by cardano-cli 11.9.0.0 when the transaction was
built: the first child (in body order) spends one input, reads one
reference input, pays twice, mints seven tokens, is valid from slot 1 to
slot 500000, registers a stake key with a deposit of 400000, withdraws
zero from a reward account and carries metadata; the second child spends
one input and pays once. The node's UTxO after inclusion held the outputs
under the two child IDs.
-}
module Test.Unit.Cardano.Read.Ledger.Fixtures.Nested
    ( richId
    , plainId
    , genesisId
    , richIn
    , plainIn
    , parentIn
    , referenceIn
    , richAddress
    , plainAddress
    , parentAddress
    , changeAddress
    , stakeKeyHash
    , newStakeKeyHash
    , policyId
    , repeatedChildTx
    ) where

import Data.ByteString
    ( ByteString
    )
import Numeric.Natural
    ( Natural
    )

-- | @cardano-cli@ ID of the first child in body order.
richId :: ByteString
richId =
    "b6d26505e977e19fc7060e448ac28e979c727e3f21b9045a1545d7acf6b1\
    \b880"

-- | @cardano-cli@ ID of the second child in body order.
plainId :: ByteString
plainId =
    "ab03c896d47e60b63cdcca0b121b67c4ca5ff88baa75527e36eb759fc93c\
    \33a6"

-- | ID of the genesis funding transaction every input spends from.
genesisId :: ByteString
genesisId =
    "1bcee06837c54c6ad4d4d8574f10a585fa1d1f7da856945da05e42370fbb\
    \d85a"

-- | Output index given to @--tx-in@.
richIn :: Natural
richIn = 1

-- | Output index given to @--tx-in@.
plainIn :: Natural
plainIn = 10

-- | Output index given to @--tx-in@.
parentIn :: Natural
parentIn = 11

-- | Output index given to @--read-only-tx-in-reference@.
referenceIn :: Natural
referenceIn = 12

-- | Address of both outputs of the first child. From @cardano-cli@.
richAddress :: ByteString
richAddress =
    "60e0b058ff5dc196ed3072f906bd48fe2652798a2c8bb1dab22a435daa"

-- | Address of the output of the second child. From @cardano-cli@.
plainAddress :: ByteString
plainAddress =
    "60a8fa532f1bbcae07fba2457abcfd4c410e825248aeabe88a34c540de"

-- | Address of the output the parent was given. From @cardano-cli@.
parentAddress :: ByteString
parentAddress =
    "602cd95bee036723573596c9b46738d8edd3a4e8fd485f019dec396e50"

-- | Change address of the parent. From @cardano-cli@.
changeAddress :: ByteString
changeAddress =
    "6059e0abc6751f4fb671eedbd64fbd35d24fb6526a516ee0861a45a928"

-- | Key whose reward account the first child withdraws from. From @cardano-cli@.
stakeKeyHash :: ByteString
stakeKeyHash =
    "c0a3d41b918d3aebc4c53c524f1633c17c99d92ee2109e07df24c732"

-- | Key the first child registers. From @cardano-cli@.
newStakeKeyHash :: ByteString
newStakeKeyHash =
    "793520cfd2d53fdb1b2a5d0d5ad91bfda93d2ef20a9764bc0da05027"

-- | @cardano-cli@ hash of the minting script of the first child.
policyId :: ByteString
policyId =
    "ef2c9d2dac7aa2d46c4fd57807a394dd7bf7f9dea8004f80d330d0a4"

-- | Derived: 'nestedBlockTx' with its second child replaced by a copy of its first.
repeatedChildTx :: ByteString
repeatedChildTx =
    "84a400d90102818258201bcee06837c54c6ad4d4d8574f10a585fa1d1f7d\
    \a856945da05e42370fbbd85a0b018282581d602cd95bee036723573596c9\
    \b46738d8edd3a4e8fd485f019dec396e501a004c4b4082581d6059e0abc6\
    \751f4fb671eedbd64fbd35d24fb6526a516ee0861a45a9281ab1f49eb302\
    \19054d178283a900d90102818258201bcee06837c54c6ad4d4d8574f10a5\
    \85fa1d1f7da856945da05e42370fbbd85a0112d90102818258201bcee068\
    \37c54c6ad4d4d8574f10a585fa1d1f7da856945da05e42370fbbd85a0c01\
    \8282581d60e0b058ff5dc196ed3072f906bd48fe2652798a2c8bb1dab22a\
    \435daa821a002dc6c0a1581cef2c9d2dac7aa2d46c4fd57807a394dd7bf7\
    \f9dea8004f80d330d0a4a1456368696c640782581d60e0b058ff5dc196ed\
    \3072f906bd48fe2652798a2c8bb1dab22a435daa1a001e8480031a0007a1\
    \2004d901028183078200581c793520cfd2d53fdb1b2a5d0d5ad91bfda93d\
    \2ef20a9764bc0da050271a00061a8005a1581de0c0a3d41b918d3aebc4c5\
    \3c524f1633c17c99d92ee2109e07df24c73200080109a1581cef2c9d2dac\
    \7aa2d46c4fd57807a394dd7bf7f9dea8004f80d330d0a4a1456368696c64\
    \070758209c844fb54b209c202a1c4751a270eda9536dfb84f9cb1826e222\
    \c64e63d5708da200d9010283825820be9cb81633bb067dd7c26153f69c66\
    \d02adb242c6ecb8f1fd5446a2fdaca40ba584028a9ebc4dc75f57d9b6c55\
    \0beae3c9e2d01e073872394f6a16608b291609ef43af6148f1082a951cf3\
    \5f1505adb39ebd2b1006ed58a5b42b275a3e177f93c4098258209c015170\
    \11eaad5fa99688beeb43d7a56a179fb5f035f5076f0ce4c035602af55840\
    \fc25cdcb47ea3596acd5aae7ba9f64c112a96ee5b895be5a4a057d372fde\
    \1ae7d70a59148a5314e166168179fabc6eb943a7dbfd5a5b3e8104234722\
    \c69220008258205d89b1a422980176c196924e1f196f61a9f8c8110f1416\
    \cd1a5f4bfdf8bfd66d5840cf085558495a8ff77f0483689992c0dcbc7c4d\
    \8cd7b550914b957cbd8403f8d3f4ae468a22611a34ee1ff9309fd676f0d8\
    \206add1cdb2fb559140a150dbfb30f01d90102818200581c59e0abc6751f\
    \4fb671eedbd64fbd35d24fb6526a516ee0861a45a928d90103a100a11905\
    \39a16377686f6a72696368206368696c6483a900d90102818258201bcee0\
    \6837c54c6ad4d4d8574f10a585fa1d1f7da856945da05e42370fbbd85a01\
    \12d90102818258201bcee06837c54c6ad4d4d8574f10a585fa1d1f7da856\
    \945da05e42370fbbd85a0c018282581d60e0b058ff5dc196ed3072f906bd\
    \48fe2652798a2c8bb1dab22a435daa821a002dc6c0a1581cef2c9d2dac7a\
    \a2d46c4fd57807a394dd7bf7f9dea8004f80d330d0a4a1456368696c6407\
    \82581d60e0b058ff5dc196ed3072f906bd48fe2652798a2c8bb1dab22a43\
    \5daa1a001e8480031a0007a12004d901028183078200581c793520cfd2d5\
    \3fdb1b2a5d0d5ad91bfda93d2ef20a9764bc0da050271a00061a8005a158\
    \1de0c0a3d41b918d3aebc4c53c524f1633c17c99d92ee2109e07df24c732\
    \00080109a1581cef2c9d2dac7aa2d46c4fd57807a394dd7bf7f9dea8004f\
    \80d330d0a4a1456368696c64070758209c844fb54b209c202a1c4751a270\
    \eda9536dfb84f9cb1826e222c64e63d5708da200d9010283825820be9cb8\
    \1633bb067dd7c26153f69c66d02adb242c6ecb8f1fd5446a2fdaca40ba58\
    \4028a9ebc4dc75f57d9b6c550beae3c9e2d01e073872394f6a16608b2916\
    \09ef43af6148f1082a951cf35f1505adb39ebd2b1006ed58a5b42b275a3e\
    \177f93c4098258209c01517011eaad5fa99688beeb43d7a56a179fb5f035\
    \f5076f0ce4c035602af55840fc25cdcb47ea3596acd5aae7ba9f64c112a9\
    \6ee5b895be5a4a057d372fde1ae7d70a59148a5314e166168179fabc6eb9\
    \43a7dbfd5a5b3e8104234722c69220008258205d89b1a422980176c19692\
    \4e1f196f61a9f8c8110f1416cd1a5f4bfdf8bfd66d5840cf085558495a8f\
    \f77f0483689992c0dcbc7c4d8cd7b550914b957cbd8403f8d3f4ae468a22\
    \611a34ee1ff9309fd676f0d8206add1cdb2fb559140a150dbfb30f01d901\
    \02818200581c59e0abc6751f4fb671eedbd64fbd35d24fb6526a516ee086\
    \1a45a928d90103a100a1190539a16377686f6a72696368206368696c64a1\
    \00d9010281825820be9cb81633bb067dd7c26153f69c66d02adb242c6ecb\
    \8f1fd5446a2fdaca40ba5840b3f6b16056f76ed66f5f87fa21d60703f607\
    \b201d7d129b5b0c72dd2b4cb47c5f00682809ee74fccec6adaceb22a139e\
    \99f18f6464e54b47f624fac3a49d6b03f6f5"
