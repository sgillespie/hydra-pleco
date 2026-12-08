module Hydra.Pleco.Api.Build
  ( Build (..),
    BuildId (..),
    BuildStatus (..),
    prettyBuildStatus,
    parseBuildStatus,
  ) where

import Data.Aeson (FromJSON, ToJSON, (.:), (.=))
import Data.Aeson qualified as Aeson
import Data.HashMap.Strict.InsOrd.Compat qualified as InsOrd
import Data.OpenApi (ToParamSchema, ToSchema (..))
import Data.OpenApi qualified as OpenApi
import Optics ((.~), (?~))
import Servant.API (FromHttpApiData, ToHttpApiData)

data Build = Build
  { bldId :: BuildId,
    bldJob :: Text,
    bldFinishTime :: Maybe Int,
    bldPackageName :: Maybe Text,
    bldSystem :: Text,
    bldDrvPath :: FilePath,
    bldStatus :: BuildStatus
  }
  deriving stock (Eq, Show, Generic)

newtype BuildId = BuildId {unBuildId :: Int}
  deriving stock (Eq, Generic, Ord, Show)
  deriving newtype
    ( ToJSON,
      FromJSON,
      FromHttpApiData,
      ToHttpApiData,
      ToParamSchema,
      ToSchema
    )

data BuildStatus
  = BuildQueued
  | BuildSucceeded
  | BuildFailed
  | BuildDepFailed
  | BuildAborted
  | BuildCancelled
  | BuildFailedWithOutput
  | BuildTimedOut
  | BuildUnsupportedSystem
  | BuildLogLimitExceeded
  | BuildNarSizeLimitExceeded
  | BuildNotDeterministic
  | BuildUnknown
  deriving stock (Bounded, Eq, Enum, Show, Generic)

instance ToJSON Build where
  toJSON Build {..} =
    Aeson.object
      [ "id" .= bldId,
        "job" .= bldJob,
        "finish_time" .= bldFinishTime,
        "package_name" .= bldPackageName,
        "system" .= bldSystem,
        "drv_path" .= bldDrvPath,
        "status" .= bldStatus
      ]
  toEncoding Build {..} =
    Aeson.pairs $
      "id" .= bldId
        <> "job" .= bldJob
        <> "finish_time" .= bldFinishTime
        <> "package_name" .= bldPackageName
        <> "system" .= bldSystem
        <> "drv_path" .= bldDrvPath
        <> "status" .= bldStatus

instance FromJSON Build where
  parseJSON = Aeson.withObject "Build" $ \val -> do
    id' <- val .: "id"
    job <- val .: "job"
    finishedAt <- val .: "finish_time"
    package <- val .: "package_name"
    system <- val .: "system"
    drvPath <- val .: "drv_path"
    status <- val .: "status"

    pure
      Build
        { bldId = id',
          bldJob = job,
          bldFinishTime = finishedAt,
          bldPackageName = package,
          bldSystem = system,
          bldDrvPath = drvPath,
          bldStatus = status
        }

instance ToSchema Build where
  declareNamedSchema _ = do
    statusSchema <- OpenApi.declareSchemaRef @BuildStatus Proxy

    let properties =
          InsOrd.fromList
            [ ("id", OpenApi.toSchemaRef @BuildId Proxy),
              ("job", OpenApi.toSchemaRef @Text Proxy),
              ("finish_time", OpenApi.toSchemaRef @Int Proxy),
              ("package_name", OpenApi.toSchemaRef @Text Proxy),
              ("system", OpenApi.toSchemaRef @Text Proxy),
              ("drv_path", OpenApi.toSchemaRef @FilePath Proxy),
              ("status", statusSchema)
            ]
        required =
          [ "id",
            "job",
            "system",
            "drv_path",
            "status"
          ]

    pure $
      OpenApi.NamedSchema (Just "Build") $
        mempty
          & #properties .~ properties
          & #required .~ required
          & #type ?~ OpenApi.OpenApiObject

instance ToJSON BuildStatus where
  toJSON = Aeson.String . prettyBuildStatus

instance FromJSON BuildStatus where
  parseJSON = Aeson.withText "BuildStatus" parseBuildStatus

instance ToSchema BuildStatus where
  declareNamedSchema _ =
    pure $
      OpenApi.NamedSchema (Just "BuildStatus") $
        mempty
          & #enum ?~ map Aeson.toJSON (universe @BuildStatus)
          & #type ?~ OpenApi.OpenApiString

parseBuildStatus :: (MonadFail m) => Text -> m BuildStatus
parseBuildStatus "QUEUED" = pure BuildQueued
parseBuildStatus "SUCCEEDED" = pure BuildSucceeded
parseBuildStatus "FAILED" = pure BuildFailed
parseBuildStatus "DEPENDENCY_FAILED" = pure BuildDepFailed
parseBuildStatus "ABORTED" = pure BuildAborted
parseBuildStatus "CANCELLED" = pure BuildCancelled
parseBuildStatus "FAILED_WITH_OUTPUT" = pure BuildFailedWithOutput
parseBuildStatus "TIMED_OUT" = pure BuildTimedOut
parseBuildStatus "UNSUPPORTED_SYSTEM" = pure BuildUnsupportedSystem
parseBuildStatus "LOG_LIMIT_EXCEEDED" = pure BuildLogLimitExceeded
parseBuildStatus "NAR_SIZE_LIMIT_EXCEEDED" = pure BuildNarSizeLimitExceeded
parseBuildStatus "NOT_DETERMINISTIC" = pure BuildNotDeterministic
parseBuildStatus "UNKNOWN" = pure BuildUnknown
parseBuildStatus e = fail (toString e)

prettyBuildStatus :: BuildStatus -> Text
prettyBuildStatus BuildQueued = "QUEUED"
prettyBuildStatus BuildSucceeded = "SUCCEEDED"
prettyBuildStatus BuildFailed = "FAILED"
prettyBuildStatus BuildDepFailed = "DEPENDENCY_FAILED"
prettyBuildStatus BuildAborted = "ABORTED"
prettyBuildStatus BuildCancelled = "CANCELLED"
prettyBuildStatus BuildFailedWithOutput = "FAILED_WITH_OUTPUT"
prettyBuildStatus BuildTimedOut = "TIMED_OUT"
prettyBuildStatus BuildUnsupportedSystem = "UNSUPPORTED_SYSTEM"
prettyBuildStatus BuildLogLimitExceeded = "LOG_LIMIT_EXCEEDED"
prettyBuildStatus BuildNarSizeLimitExceeded = "NAR_SIZE_LIMIT_EXCEEDED"
prettyBuildStatus BuildNotDeterministic = "NOT_DETERMINISTIC"
prettyBuildStatus BuildUnknown = "UNKNOWN"
