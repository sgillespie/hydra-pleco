module Hydra.Pleco.Server.Handlers.Builds.DB
  ( fromBuild,
    toBuild,
  ) where

import Hydra.Pleco.Api qualified as Api
import Hydra.Pleco.Server.DB.Hydra qualified as Db
import Rel8 (Result)

fromBuild :: Db.Build Result -> Api.Build
fromBuild Db.Build {..} =
  Api.Build
    { bldId = Api.BuildId $ fromIntegral (Db.unBuildId bldId),
      bldJob = bldJobName,
      bldFinishTime = if bldIsFinished then fromIntegral <$> bldStopTime else Nothing,
      bldPackageName = bldNixName,
      bldSystem = bldSystem,
      bldDrvPath = toString bldDrvPath,
      bldStatus = status'
    }
  where
    -- Restarting a build resets finished, but leaves the previous buildstatus and
    -- stoptime in place
    status'
      | bldIsFinished = maybe Api.BuildUnknown fromBuildStatus bldBuildStatus
      | otherwise = Api.BuildQueued

-- | Transform a DB 'buildstatus' to an 'Api.BuildStatus' matching to Hydra's backend.
-- Returns 'Api.BuildUnknown' on unexpected values.
fromBuildStatus :: Int64 -> Api.BuildStatus
fromBuildStatus 0 = Api.BuildSucceeded
fromBuildStatus 1 = Api.BuildFailed
fromBuildStatus 2 = Api.BuildDepFailed
fromBuildStatus 3 = Api.BuildAborted
fromBuildStatus 4 = Api.BuildCancelled
fromBuildStatus 6 = Api.BuildFailedWithOutput
fromBuildStatus 7 = Api.BuildTimedOut
fromBuildStatus 9 = Api.BuildUnsupportedSystem
fromBuildStatus 10 = Api.BuildLogLimitExceeded
fromBuildStatus 11 = Api.BuildNarSizeLimitExceeded
fromBuildStatus 12 = Api.BuildNotDeterministic
fromBuildStatus _ = Api.BuildUnknown

-- | Transform an 'Api.Build' to a 'Db.Build'. Any fields not mapped are hardcoded.
toBuild :: Api.Jobset -> Api.Build -> Db.Build Result
toBuild Api.Jobset {jsId} Api.Build {..} =
  Db.Build
    { bldId = Db.BuildId $ fromIntegral (Api.unBuildId bldId),
      bldIsFinished = isFinished,
      bldJobsetId = Db.JobsetId $ fromIntegral (Api.unJobsetId jsId),
      bldJobName = bldJob,
      bldNixName = bldPackageName,
      bldDescription = Nothing,
      bldDrvPath = toText bldDrvPath,
      bldSystem = bldSystem,
      bldLicense = Nothing,
      bldHomepage = Nothing,
      bldMaintainers = Nothing,
      bldMaxSilent = 3600,
      bldTimeout = 36000,
      bldIsChannel = False,
      bldIsCurrent = False,
      bldPriority = 0,
      bldGlobalPriority = 0,
      bldStartTime = Nothing,
      bldStopTime = fromIntegral <$> bldFinishTime,
      bldIsCachedBuild = Nothing,
      bldBuildStatus = status',
      bldSize = Nothing,
      bldClosureSize = Nothing,
      bldReleaseName = Nothing,
      bldKeep = 0,
      bldNotificationPendingSince = Nothing
    }
  where
    isFinished = bldStatus /= Api.BuildQueued
    status' = toBuildStatus bldStatus

-- | Transform an 'Api.BuildStatus' to a DB 'buildstatus' matching Hydra's backend.
-- Returns 'Nothing' if the build is queued. If the value is 'Api.BuildUnknown', returns
-- 'Just 5', which is no longer used by Hydra, and will be read back as 'Api.BuildUnknown'.
toBuildStatus :: Api.BuildStatus -> Maybe Int64
toBuildStatus Api.BuildQueued = Nothing
toBuildStatus Api.BuildSucceeded = Just 0
toBuildStatus Api.BuildFailed = Just 1
toBuildStatus Api.BuildDepFailed = Just 2
toBuildStatus Api.BuildAborted = Just 3
toBuildStatus Api.BuildCancelled = Just 4
toBuildStatus Api.BuildFailedWithOutput = Just 6
toBuildStatus Api.BuildTimedOut = Just 7
toBuildStatus Api.BuildUnsupportedSystem = Just 9
toBuildStatus Api.BuildLogLimitExceeded = Just 10
toBuildStatus Api.BuildNarSizeLimitExceeded = Just 11
toBuildStatus Api.BuildNotDeterministic = Just 12
-- Hydra no longer uses 5, so it reads back as unknown
toBuildStatus Api.BuildUnknown = Just 5
