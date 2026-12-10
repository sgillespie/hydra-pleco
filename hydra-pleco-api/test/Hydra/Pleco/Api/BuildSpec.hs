module Hydra.Pleco.Api.BuildSpec (spec) where

import Hydra.Pleco.Api.Gen qualified as Gen

import Data.Aeson qualified as Aeson
import Data.OpenApi.Schema.Validation (validateToJSON)
import Hedgehog (forAll, (===))
import Hydra.Pleco.Api.Build (BuildStatus, parseBuildStatus, prettyBuildStatus)
import Test.Hspec (Spec, describe, it)
import Test.Hspec.Hedgehog (hedgehog, tripping)

spec :: Spec
spec =
  describe "Hydra.Pleco.Api.Build" $ do
    describe "Build" $ do
      it "round-trips through Aeson" $
        hedgehog $ do
          build <- forAll Gen.build
          tripping build Aeson.encode Aeson.eitherDecode

      it "toJSON and toEncoding matches" $
        hedgehog $ do
          build <- forAll Gen.build
          Aeson.decode (Aeson.encode build) === Just (Aeson.toJSON build)

      it "conforms to its OpenApi schema" $
        hedgehog $ do
          build <- forAll Gen.build
          validateToJSON build === []

    describe "BuildStatus" $ do
      it "round-trips through parseBuild" $
        hedgehog $ do
          build <- forAll Gen.buildStatus
          tripping build prettyBuildStatus (parseBuildStatus @(Either Text))

      it "toJSON and prettyBuild matches" $
        hedgehog $ do
          build <- forAll Gen.buildStatus
          Aeson.String (prettyBuildStatus build) === Aeson.toJSON build

      it "fromJSON and parseBuild matches" $
        hedgehog $ do
          buildStatus <- forAll Gen.buildStatus
          let buildStatusTxt = prettyBuildStatus buildStatus
              mkJsonString = ("\"" <>) . (<> "\"")

          parseBuildStatus buildStatusTxt
            === Aeson.eitherDecode (encodeUtf8 $ mkJsonString buildStatusTxt)

      it "toJSON and toEncoding matches" $
        hedgehog $ do
          build <- forAll Gen.buildStatus
          Aeson.decode (Aeson.encode build) === Just (Aeson.toJSON build)

      it "conforms to its OpenApi schema" $
        hedgehog $ do
          build <- forAll Gen.buildStatus
          validateToJSON build === []
