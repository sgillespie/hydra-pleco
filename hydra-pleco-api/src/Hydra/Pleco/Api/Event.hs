module Hydra.Pleco.Api.Event
  ( JobsetEventApi (..),
    JobsetEvent (..),
    EventType (..),
    jobsetEventApi,
  ) where

import Hydra.Pleco.Api.Jobset (JobsetName)
import Hydra.Pleco.Api.Project (ProjectId (..))

import Data.Aeson
  ( FromJSON,
    KeyValue (..),
    ToJSON,
    (.:),
  )
import Data.Aeson qualified as Aeson
import Data.HashMap.Strict.InsOrd.Compat qualified as InsOrd
import Data.OpenApi (ToSchema)
import Data.OpenApi qualified as OpenApi
import Optics ((.~), (?~))
import Servant.API (JSON, Post, ReqBody, (:-), (:>))

newtype JobsetEventApi mode = JobsetEventApi
  { webhook :: mode :- ReqBody '[JSON] JobsetEvent :> Post '[JSON] ()
  }
  deriving stock (Generic)

jobsetEventApi :: Proxy JobsetEventApi
jobsetEventApi = Proxy

data JobsetEvent = JobsetEvent
  { jeEventType :: EventType,
    jeProject :: ProjectId,
    jeJobset :: JobsetName
  }
  deriving stock (Eq, Show, Generic)

instance ToSchema JobsetEvent where
  declareNamedSchema _ = do
    eventTypeSchema <- OpenApi.declareSchemaRef (Proxy @EventType)

    let properties =
          InsOrd.fromList
            [ ("event_type", eventTypeSchema),
              ("project", OpenApi.toSchemaRef (Proxy @ProjectId)),
              ("jobset", OpenApi.toSchemaRef (Proxy @JobsetName))
            ]

    pure $
      OpenApi.NamedSchema (Just "JobsetEvent") $
        mempty
          & #properties .~ properties
          & #required .~ ["event_type", "project", "jobset"]
          & #type ?~ OpenApi.OpenApiObject

instance ToJSON JobsetEvent where
  toJSON JobsetEvent {..} =
    Aeson.object
      [ "event_type" .= jeEventType,
        "project" .= jeProject,
        "jobset" .= jeJobset
      ]

  toEncoding JobsetEvent {..} =
    Aeson.pairs $
      "event_type" .= jeEventType
        <> "project" .= jeProject
        <> "jobset" .= jeJobset

instance FromJSON JobsetEvent where
  parseJSON = Aeson.withObject "JobsetEvent" $ \val -> do
    eventType <- val .: "event_type"
    project <- val .: "project"
    jobset <- val .: "jobset"

    pure
      JobsetEvent
        { jeEventType = eventType,
          jeProject = project,
          jeJobset = jobset
        }

data EventType
  = EventEvalStarted
  | EventEvalAdded
  | EventEvalCached
  | EventEvalFailed
  | EventBuildQueued
  | EventCachedBuildQueued
  | EventBuildStarted
  | EventBuildFinished
  | EventCachedBuildFinished
  deriving stock (Bounded, Eq, Enum, Ord, Show, Generic)

instance ToSchema EventType where
  declareNamedSchema _ =
    pure $
      OpenApi.NamedSchema (Just "EventType") $
        mempty
          & #enum ?~ map Aeson.toJSON (universe @EventType)
          & #type ?~ OpenApi.OpenApiString

instance ToJSON EventType where
  toJSON EventEvalStarted = "eval_started"
  toJSON EventEvalAdded = "eval_added"
  toJSON EventEvalCached = "eval_cached"
  toJSON EventEvalFailed = "eval_failed"
  toJSON EventBuildQueued = "build_queued"
  toJSON EventCachedBuildQueued = "cached_build_queued"
  toJSON EventBuildStarted = "build_started"
  toJSON EventBuildFinished = "build_finished"
  toJSON EventCachedBuildFinished = "cached_build_finished"

instance FromJSON EventType where
  parseJSON = Aeson.withText "EventType" $ \case
    "eval_started" -> pure EventEvalStarted
    "eval_added" -> pure EventEvalAdded
    "eval_cached" -> pure EventEvalCached
    "eval_failed" -> pure EventEvalFailed
    "build_queued" -> pure EventBuildQueued
    "cached_build_queued" -> pure EventCachedBuildQueued
    "build_started" -> pure EventBuildStarted
    "build_finished" -> pure EventBuildFinished
    "cached_build_finished" -> pure EventCachedBuildFinished
    e -> fail (toString e)
