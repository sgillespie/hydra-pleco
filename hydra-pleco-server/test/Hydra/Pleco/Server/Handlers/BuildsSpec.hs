module Hydra.Pleco.Server.Handlers.BuildsSpec (spec) where

import Hydra.Pleco.Api qualified as Api
import Hydra.Pleco.Api.Gen qualified as ApiGen
import Hydra.Pleco.Server.DB.Hydra (Build (..))
import Hydra.Pleco.Server.Gen qualified as Gen
import Hydra.Pleco.Server.Handlers.Builds.DB (fromBuild, toBuild)

import Hedgehog (Gen, forAll)
import Hedgehog.Gen qualified as Gen
import Hedgehog.Range qualified as Range
import Test.Hspec (Spec, describe, it)
import Test.Hspec.Hedgehog (hedgehog, tripping, (===))

spec :: Spec
spec = describe "Hydra.Pleco.Server.Handlers.Builds" $ do
  describe "toBuild" $ do
    it "round-trips through the DB type" $
      hedgehog $ do
        jobset <- forAll ApiGen.jobset
        build <- forAll apiBuild
        tripping build (toBuild jobset) (Identity . fromBuild)

    it "sets finished consistent with status" $ do
      hedgehog $ do
        jobset <- forAll ApiGen.jobset
        build <- forAll apiBuild
        let build' = toBuild jobset build

        bldIsFinished build' === isJust (bldBuildStatus build')

  describe "fromBuild" $ do
    it "serves unfinished builds as queued" $
      hedgehog $ do
        build <- forAll Gen.build
        let build' = fromBuild build {bldIsFinished = False}
        Api.bldStatus build' === Api.BuildQueued
        Api.bldFinishTime build' === Nothing

    it "serves unrecognised statuses as unknown" $
      hedgehog $ do
        build <- forAll Gen.build
        status <- forAll unknownStatus
        let build' = build {bldIsFinished = True, bldBuildStatus = status}
        Api.bldStatus (fromBuild build') === Api.BuildUnknown

-- | Generate an 'Api.Build'. Queued builds have no finish time, since they're discarded by fromBuild
apiBuild :: Gen Api.Build
apiBuild = do
  build <- ApiGen.build
  pure $
    if Api.bldStatus build == Api.BuildQueued
      then build {Api.bldFinishTime = Nothing}
      else build

-- | Generate an "unknown" status. According to Hydra, these statuses are unknown:
-- obsolete (5), steps only (8), out of range, or missing from a finished build
unknownStatus :: Gen (Maybe Int64)
unknownStatus =
  Gen.choice
    [ pure Nothing,
      Just <$> Gen.element [5, 8],
      Just <$> Gen.int64 (Range.linear 13 maxBound),
      Just <$> Gen.int64 (Range.linear minBound (-1))
    ]
