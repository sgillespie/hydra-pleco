module Hydra.Pleco.Api
  ( HydraApi (..),
    WebhooksApi (..),
    HydraApp (..),
    ProblemJSON,
    ProblemDetails (..),
    ProblemType (..),
    StatusCode (..),
    problemTypeUri,
    problemTypeTitle,
    parseProblemType,
    HealthJSON,
    Health (..),
    Subscription (..),
    JobsetEventApi (..),
    JobsetEvent (..),
    EventType (..),
    ProjectsApi (..),
    Project (..),
    ProjectId (..),
    JobsetsApi (..),
    Jobset (..),
    JobsetId (..),
    JobsetName (..),
    JobsetState (..),
    JobsetType (..),
    EvalsApi (..),
    Eval (..),
    EvalId (..),
    BuildsApi (..),
    Build (..),
    BuildId (..),
    BuildStatus (..),
    hydraApi,
    jobsetEventApi,
  ) where

import Hydra.Pleco.Api.Build (Build (..), BuildId (..), BuildStatus (..))
import Hydra.Pleco.Api.Eval (Eval (..), EvalId (..))
import Hydra.Pleco.Api.Event
  ( EventType (..),
    JobsetEvent (..),
    JobsetEventApi (..),
    jobsetEventApi,
  )
import Hydra.Pleco.Api.Jobset
  ( Jobset (..),
    JobsetId (..),
    JobsetName (..),
    JobsetState (..),
    JobsetType (..),
  )
import Hydra.Pleco.Api.Project (Project (..), ProjectId (..))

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
import Network.HTTP.Media ((//))
import Network.URI (nullURI, parseURIReference)
import Optics ((.~), (?~))
import Servant.API
import Servant.Swagger.UI (SwaggerSchemaUI)

-- | Documented API routes. OpenApi spec is generated from this.
data HydraApi mode = HydraApi
  { apiHealth :: mode :- "health" :> Get '[HealthJSON] Health,
    apiWebhooks :: mode :- "webhooks" :> NamedRoutes WebhooksApi,
    apiProjects :: mode :- "projects" :> NamedRoutes ProjectsApi,
    apiJobsets :: mode :- "jobsets" :> NamedRoutes JobsetsApi,
    apiEvals :: mode :- "evals" :> NamedRoutes EvalsApi,
    apiBuilds :: mode :- "builds" :> NamedRoutes BuildsApi
  }
  deriving stock (Generic)

data WebhooksApi mode = WebhooksApi
  { whaSubscribe :: mode :- ReqBody '[JSON] Subscription :> PostCreated '[JSON] Subscription,
    whaList :: mode :- Get '[JSON] [Subscription]
  }
  deriving stock (Generic)

data ProjectsApi mode = ProjectsApi
  { prjaList :: mode :- Get '[JSON] [Project],
    prjaGet :: mode :- Capture "id" ProjectId :> Get '[JSON] Project,
    prjaJobsets
      :: mode
        :- Capture "id" ProjectId
          :> "jobsets"
          :> QueryParam "name" JobsetName
          :> Get '[JSON] [Jobset]
  }
  deriving stock (Generic)

data JobsetsApi mode = JobsetsApi
  { jsaGet :: mode :- Capture "id" JobsetId :> Get '[JSON] Jobset,
    jsaEvals :: mode :- Capture "id" JobsetId :> "evals" :> Get '[JSON] [Eval]
  }
  deriving stock (Generic)

data EvalsApi mode = EvalsApi
  { evaGet :: mode :- Capture "id" EvalId :> Get '[JSON] Eval,
    evaBuilds :: mode :- Capture "id" EvalId :> "builds" :> Get '[JSON] [Build]
  }
  deriving stock (Generic)

newtype BuildsApi mode = BuildsApi
  {bdaGet :: mode :- Capture "id" BuildId :> Get '[JSON] Build}
  deriving stock (Generic)

-- | The full Rest API application: the documented routes plus the Swagger UI.
data HydraApp mode = HydraApp
  { appApi :: mode :- NamedRoutes HydraApi,
    appDocs :: mode :- SwaggerSchemaUI "swagger-ui" "swagger.json"
  }
  deriving stock (Generic)

data ProblemDetails = ProblemDetails
  { pdType :: URI,
    pdStatus :: StatusCode,
    pdTitle :: Text,
    pdDetail :: Text
  }
  deriving stock (Eq, Ord, Show)

newtype StatusCode = StatusCode {unStatusCode :: Int}
  deriving stock (Eq, Ord, Show)
  deriving newtype (FromJSON, ToJSON)

-- | Identifies a 'ProblemDetails' type. This is rendered in JSON as a URI reference
-- defined by RFC-9457.
data ProblemType
  = NoSuchProject
  | NoSuchJobset
  | NoSuchEval
  | NoSuchBuild
  deriving stock (Bounded, Eq, Enum, Ord, Show)

-- | Renders a 'ProblemType' as a URI reference.
problemTypeUri :: ProblemType -> URI
problemTypeUri NoSuchProject = nullURI {uriPath = "/problems/no-such-project"}
problemTypeUri NoSuchJobset = nullURI {uriPath = "/problems/no-such-jobset"}
problemTypeUri NoSuchEval = nullURI {uriPath = "/problems/no-such-eval"}
problemTypeUri NoSuchBuild = nullURI {uriPath = "/problems/no-such-build"}

-- | Renders the title of a 'ProblemType'. RFC-9457 specifies that it SHOULD NOT change
-- from occurence to occurence of the problem.
problemTypeTitle :: ProblemType -> Text
problemTypeTitle NoSuchProject = "No such project"
problemTypeTitle NoSuchJobset = "No such jobset"
problemTypeTitle NoSuchEval = "No such eval"
problemTypeTitle NoSuchBuild = "No such build"

-- | Parse a 'ProblemType' from a URI reference, if it matches one we know.
parseProblemType :: URI -> Maybe ProblemType
parseProblemType uri = find ((== uri) . problemTypeUri) universe

data ProblemJSON

newtype Health = Health
  {hlStatus :: Text}
  deriving stock (Eq, Show, Generic)

data HealthJSON

newtype Subscription = Subscription
  {subUrl :: Text}
  deriving stock (Eq, Show, Generic)

instance ToSchema ProblemDetails where
  -- Adapted from: https://opensource.zalando.com/restful-api-guidelines/models/problem-1.0.1.yaml
  declareNamedSchema _ = do
    let properties =
          InsOrd.fromList
            [ ("type", typeProp),
              ("status", OpenApi.toSchemaRef @Int Proxy),
              ("title", OpenApi.toSchemaRef @Text Proxy),
              ("detail", OpenApi.toSchemaRef @Text Proxy)
            ]

        typeProp =
          OpenApi.Inline $
            OpenApi.toSchema @Text Proxy
              & #format ?~ "uri-reference"

        required = ["type", "status", "title", "detail"]

    pure $
      OpenApi.NamedSchema (Just "Problem") $
        mempty
          & #properties .~ properties
          & #required .~ required
          & #type ?~ OpenApi.OpenApiObject

instance ToJSON ProblemDetails where
  toJSON ProblemDetails {..} =
    Aeson.object
      [ "type" .= pdType,
        "status" .= unStatusCode pdStatus,
        "title" .= pdTitle,
        "detail" .= pdDetail
      ]

  toEncoding ProblemDetails {..} =
    Aeson.pairs $
      "type" .= pdType
        <> "status" .= unStatusCode pdStatus
        <> "title" .= pdTitle
        <> "detail" .= pdDetail

instance FromJSON ProblemDetails where
  parseJSON = Aeson.withObject "ProblemDetails" $ \val -> do
    ty <- val .: "type"
    statusCode <- val .: "status"
    title <- val .: "title"
    detail <- val .: "detail"

    typeUri <- maybe (fail "Invalid URI reference") pure $ parseURIReference ty

    pure
      ProblemDetails
        { pdType = typeUri,
          pdStatus = statusCode,
          pdTitle = title,
          pdDetail = detail
        }

instance Accept ProblemJSON where
  contentType _ = "application" // "problem+json"

instance (ToJSON json) => MimeRender ProblemJSON json where
  mimeRender _ = Aeson.encode

instance (FromJSON json) => MimeUnrender ProblemJSON json where
  mimeUnrender _ = Aeson.eitherDecode

instance ToSchema Health where
  declareNamedSchema _ = do
    let properties = InsOrd.fromList [("status", OpenApi.toSchemaRef @Text Proxy)]

    pure $
      OpenApi.NamedSchema (Just "Health") $
        mempty
          & #properties .~ properties
          & #required .~ ["status"]
          & #type ?~ OpenApi.OpenApiObject

instance ToJSON Health where
  toJSON Health {hlStatus} =
    Aeson.object
      [ "status" .= hlStatus
      ]

  toEncoding Health {hlStatus} =
    Aeson.pairs $
      "status" .= hlStatus

instance FromJSON Health where
  parseJSON = Aeson.withObject "Health" $ \val ->
    Health
      <$> val .: "status"

instance Accept HealthJSON where
  contentType _ = "application" // "health+json"

instance (ToJSON json) => MimeRender HealthJSON json where
  mimeRender _ = Aeson.encode

instance (FromJSON json) => MimeUnrender HealthJSON json where
  mimeUnrender _ = Aeson.eitherDecode

instance ToSchema Subscription where
  declareNamedSchema _ = do
    let properties = InsOrd.fromList [("url", OpenApi.toSchemaRef @Text Proxy)]

    pure $
      OpenApi.NamedSchema (Just "Subscription") $
        mempty
          & #properties .~ properties
          & #required .~ ["url"]
          & #type ?~ OpenApi.OpenApiObject

instance ToJSON Subscription where
  toJSON Subscription {subUrl} = Aeson.object ["url" .= subUrl]
  toEncoding Subscription {subUrl} = Aeson.pairs $ "url" .= subUrl

instance FromJSON Subscription where
  parseJSON = Aeson.withObject "Subscription" $ \val ->
    Subscription <$> val .: "url"

hydraApi :: Proxy HydraApi
hydraApi = Proxy
