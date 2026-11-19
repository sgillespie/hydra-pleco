module Hydra.Pleco.Server.Handlers.Builds
  ( buildsHandler,
    listBuildsHandler,
  ) where

import Hydra.Pleco.Api
  ( Build (..),
    BuildId (..),
    BuildsApi (..),
    EvalId (..),
  )
import Hydra.Pleco.Server.DB qualified as DB
import Hydra.Pleco.Server.Error (noSuchBuildError, noSuchEvalError)
import Hydra.Pleco.Server.Handlers.Builds.DB (fromBuild)
import Hydra.Pleco.Server.Monad (PlecoServerEnv (..), PlecoServerT)

import Servant (Handler, HasServer (..), NamedRoutes, throwError)

buildsHandler :: ServerT (NamedRoutes BuildsApi) (PlecoServerT Handler)
buildsHandler =
  BuildsApi
    { bdaGet = getBuildHandler
    }

listBuildsHandler :: EvalId -> PlecoServerT Handler [Build]
listBuildsHandler eval@(EvalId evalId) = do
  pool <- asks pseDbPool

  -- Look up the eval, then its builds. If the eval does not exist, the result is
  -- 'Nothing', otherwise it's 'Just builds'
  dbBuilds <- DB.runSession pool . runMaybeT $ do
    _ <- MaybeT $ DB.statement () (DB.jobsetEvalById jobsetEval)
    lift $ DB.statement () (DB.buildsByJobsetEval jobsetEval)

  maybe
    (throwError $ noSuchEvalError eval)
    (pure . map fromBuild)
    dbBuilds
  where
    jobsetEval = DB.JobsetEvalId (fromIntegral evalId)

getBuildHandler :: BuildId -> PlecoServerT Handler Build
getBuildHandler bld@(BuildId bldId) = do
  pool <- asks pseDbPool

  dbBuild <- DB.runSession pool $ DB.statement () (DB.buildById dbBuildId)
  maybe
    (throwError $ noSuchBuildError bld)
    (pure . fromBuild)
    dbBuild
  where
    dbBuildId = DB.BuildId (fromIntegral bldId)
