module Hydra.Pleco.Api.OpenApi
  ( hydraOpenApi,
  ) where

import Hydra.Pleco.Api (HydraApi, JobsetEvent, ProblemDetails)

import Data.HashMap.Strict.InsOrd.Compat qualified as InsOrd
import Data.OpenApi
  ( Callback,
    Definitions,
    OpenApi,
    Operation,
    PathItem,
    Referenced,
    RequestBody,
    Response,
    Responses,
    Schema,
  )
import Data.OpenApi qualified as OpenApi
import Data.OpenApi.Declare (evalDeclare, execDeclare)
import Optics (AffineTraversal', At (..), Lens', (%), (%?), (%~), (.~), (?~))
import Optics.Extra (_Just)
import Servant.API (NamedRoutes)
import Servant.OpenApi (HasOpenApi (..))

notFoundResponses :: [(FilePath, Text)]
notFoundResponses =
  [ ("/projects/{id}", "No such project with `id`."),
    ("/projects/{id}/jobsets", "No such project with `id`."),
    ("/jobsets/{id}", "No such jobset with `id`."),
    ("/jobsets/{id}/evals", "No such jobset with `id`."),
    ("/evals/{id}", "No such eval with `id`."),
    ("/evals/{id}/builds", "No such eval with `id`."),
    ("/builds/{id}", "No such build with `id`.")
  ]

hydraOpenApi :: OpenApi
hydraOpenApi =
  toOpenApi @(NamedRoutes HydraApi) Proxy
    & addJobsetEventCallback
    & addProblemResponses

addJobsetEventCallback :: OpenApi -> OpenApi
addJobsetEventCallback api =
  api
    & #components % #schemas %~ (<> mkEventSchema)
    & #components % #callbacks % at "jobsetEvent" ?~ mkEventCallback
    & pathCallbacks #post "/webhooks" % at "jobsetEvent" ?~ mkCallbackEventRef
  where
    mkEventSchema :: Definitions Schema
    mkEventSchema =
      execDeclare (OpenApi.declareSchemaRef (Proxy @JobsetEvent)) mempty

    mkEventCallback :: Callback
    mkEventCallback =
      OpenApi.Callback $
        InsOrd.fromList [("{$request.body#/url}", mempty & #post ?~ mkEventOp)]

    mkEventOp :: Operation
    mkEventOp =
      mempty
        & #summary ?~ "Hydra Jobset event notification"
        & #description ?~ "Posted to each registered url on Hydra jobset events."
        & #requestBody ?~ OpenApi.Inline mkReqBody
        & #responses % at 200 ?~ OpenApi.Inline mempty

    mkReqBody :: RequestBody
    mkReqBody =
      mempty
        & #required ?~ True
        & #content % at "application/json" ?~ mkMediaType

    mkCallbackEventRef :: Referenced Callback
    mkCallbackEventRef = OpenApi.Ref (OpenApi.Reference "jobsetEvent")

    mkMediaType = mempty & #schema ?~ OpenApi.Ref (OpenApi.Reference "JobsetEvent")

addProblemResponses :: OpenApi -> OpenApi
addProblemResponses api =
  api
    & #components % #schemas %~ (<> mkProblemSchema)
    & #components % #responses % at "Problem" ?~ mkProblemResponse "Problem details"
    & flip (foldr $ uncurry addNotFound) notFoundResponses
  where
    mkProblemSchema :: Definitions Schema
    mkProblemSchema = execDeclare (OpenApi.declareSchemaRef @ProblemDetails Proxy) mempty

    addNotFound path desc =
      pathResponses #get path
        % at 404
        ?~ OpenApi.Inline (mkProblemResponse desc)

mkProblemResponse :: Text -> Response
mkProblemResponse desc =
  mempty
    & evalDeclare
      (OpenApi.declareResponse @ProblemDetails "application/problem+json" Proxy)
    & #description .~ desc

pathResponses
  :: Lens' PathItem (Maybe Operation)
  -> FilePath
  -> AffineTraversal' OpenApi Responses
pathResponses method path = #paths % at path % _Just % method % _Just % #responses

pathCallbacks
  :: Lens' PathItem (Maybe Operation)
  -> FilePath
  -> AffineTraversal' OpenApi (Definitions (Referenced Callback))
pathCallbacks method path = #paths % at path %? method %? #callbacks
