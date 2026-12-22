{- |
Copyright: © 2026 Cardano Foundation
License: Apache-2.0

Hex decoding of the test fixtures.
-}
module Test.Unit.Cardano.Read.Ledger.Hex
    ( unhex
    , hex
    ) where

import Prelude

import Data.ByteArray.Encoding
    ( Base (..)
    , convertFromBase
    , convertToBase
    )
import Data.ByteString
    ( ByteString
    )

-- | Decode a fixture; a malformed fixture fails the test that uses it.
unhex :: ByteString -> IO ByteString
unhex = either fail pure . convertFromBase Base16

-- | Hex encode, so that a mismatch reads well.
hex :: ByteString -> ByteString
hex = convertToBase Base16
