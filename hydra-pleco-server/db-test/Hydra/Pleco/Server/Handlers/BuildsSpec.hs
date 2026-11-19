module Hydra.Pleco.Server.Handlers.BuildsSpec (spec) where

import Hydra.Pleco.Api qualified as Api
import Hydra.Pleco.Client qualified as Client
import Hydra.Pleco.Server.TestApp qualified as TestApp

import Hasql.Pool (Pool)
import Network.HTTP.Types (status404)
import Test.Hspec (SpecWith, describe, it, shouldBe, shouldMatchList, shouldThrow)
import UnliftIO (try)

spec :: SpecWith (Text, Pool)
spec = describe "Hydra.Pleco.Server.Handlers.Builds" $ do
  describe "builds" $ do
    describe "listBuilds" $ do
      it "lists every build for an eval" $
        TestApp.withPlecoServer $ \port -> do
          builds <- TestApp.client port $ Client.listBuilds (Api.EvalId 1)
          map Api.bldId builds `shouldMatchList` [Api.BuildId 1]

      it "returns empty list when eval has no builds" $ do
        TestApp.withPlecoServer $ \port -> do
          builds <- TestApp.client port $ Client.listBuilds (Api.EvalId 2)
          map Api.bldId builds `shouldMatchList` []

      it "returns 404 when eval does not exist" $
        TestApp.withPlecoServerCatching $ \port -> do
          TestApp.client port (Client.listBuilds $ Api.EvalId 999)
            `shouldThrow` TestApp.hasStatus status404

      it "serves problem+json when eval does not exit" $
        TestApp.withPlecoServerCatching $ \port -> do
          result <- try . TestApp.client port $ Client.listBuilds (Api.EvalId 999)
          TestApp.withProblemResponse result $ \problem ->
            Api.pdType problem `shouldBe` Api.problemTypeUri Api.NoSuchEval

    describe "getBuild" $ do
      it "serves the expected build" $
        TestApp.withPlecoServer $ \port -> do
          build <- TestApp.client port $ Client.getBuild (Api.BuildId 1)
          Api.bldId build `shouldBe` Api.BuildId 1

      it "returns 404 with build does not exist" $
        TestApp.withPlecoServerCatching $ \port -> do
          TestApp.client port (Client.getBuild $ Api.BuildId 999)
            `shouldThrow` TestApp.hasStatus status404

      it "serves problem+json when build does not exist" $
        TestApp.withPlecoServerCatching $ \port -> do
          result <- try . TestApp.client port $ Client.getBuild (Api.BuildId 999)
          TestApp.withProblemResponse result $ \problem ->
            Api.pdType problem `shouldBe` Api.problemTypeUri Api.NoSuchBuild
