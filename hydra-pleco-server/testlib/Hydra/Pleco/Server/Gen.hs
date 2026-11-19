module Hydra.Pleco.Server.Gen
  ( project,
    jobsetEval,
    jobsetEvalId,
    build,
    buildId,
    hydraNotification,
  ) where

import Hydra.Pleco.Api.Gen qualified as ApiGen
import Hydra.Pleco.Server.DB.Hydra
  ( Build (..),
    BuildId (..),
    HydraNotification (..),
    JobsetEval (..),
    JobsetEvalId (..),
    JobsetId (..),
    Project (..),
  )

import Hedgehog (Gen)
import Hedgehog.Gen qualified as Gen
import Hedgehog.Range qualified as Range
import Rel8 (Result)

project :: Gen (Project Result)
project = do
  name <- ApiGen.title
  displayName <- ApiGen.title
  description <- Gen.maybe ApiGen.title
  enabled <- Gen.bool
  hidden <- Gen.bool
  owner <- ApiGen.title
  homepage <- Gen.maybe ApiGen.url
  declFile <- Gen.maybe ApiGen.url
  declType <- Gen.maybe ApiGen.title
  enableDynCmd <- Gen.bool

  pure
    Project
      { prjName = name,
        prjDisplayName = displayName,
        prjDescription = description,
        prjEnabled = enabled,
        prjHidden = hidden,
        prjOwner = owner,
        prjHomepage = homepage,
        prjDeclFile = declFile,
        prjDeclType = declType,
        prjEnableDynCmd = enableDynCmd
      }

jobsetEval :: Gen (JobsetEval Result)
jobsetEval = do
  id' <- jobsetEvalId
  jobsetId' <- jobsetId
  timestamp <- genId
  checkoutTime <- genId
  evalTime <- genId
  -- Hydra stores hasnewbuilds as a 0/1 flag
  hasNewBuilds <- Gen.element [0, 1]
  hash' <- ApiGen.title
  numBuilds <- Gen.maybe genId
  numSucceeded <- Gen.maybe genId
  flake <- Gen.maybe ApiGen.url

  pure
    JobsetEval
      { jseId = id',
        jseJobsetId = jobsetId',
        jseTimestamp = timestamp,
        jseCheckoutTime = checkoutTime,
        jseEvalTime = evalTime,
        jseHasNewBuilds = hasNewBuilds,
        jseHash = hash',
        jseNumBuilds = numBuilds,
        jseNumSucceeded = numSucceeded,
        jseFlake = flake
      }

build :: Gen (Build Result)
build = do
  id' <- buildId
  isFinished <- Gen.bool
  jobsetId' <- jobsetId
  jobName <- ApiGen.title
  nixName <- Gen.maybe ApiGen.title
  description <- Gen.maybe ApiGen.title
  drvPath <- toString <$> ApiGen.title
  system <- ApiGen.title
  license <- Gen.maybe ApiGen.title
  homepage <- Gen.maybe ApiGen.title
  maintainers <- Gen.maybe ApiGen.title
  maxSilent <- genId
  timeout <- genId
  isChannel <- Gen.bool
  isCurrent <- Gen.bool
  priority <- genId
  globalPriority <- genId
  startTime <- Gen.maybe genId
  stopTime <- Gen.maybe genId
  isCachedBuild <- Gen.maybe Gen.bool
  buildStatus <- Gen.maybe genId
  size <- Gen.maybe genId
  closureSize <- Gen.maybe genId
  releaseName <- Gen.maybe ApiGen.title
  keep <- genId
  pendingSince <- Gen.maybe genId

  pure
    Build
      { bldId = id',
        bldIsFinished = isFinished,
        bldJobsetId = jobsetId',
        bldJobName = jobName,
        bldNixName = nixName,
        bldDescription = description,
        bldDrvPath = toText drvPath,
        bldSystem = system,
        bldLicense = license,
        bldHomepage = homepage,
        bldMaintainers = maintainers,
        bldMaxSilent = maxSilent,
        bldTimeout = timeout,
        bldIsChannel = isChannel,
        bldIsCurrent = isCurrent,
        bldPriority = priority,
        bldGlobalPriority = globalPriority,
        bldStartTime = startTime,
        bldStopTime = stopTime,
        bldIsCachedBuild = isCachedBuild,
        bldBuildStatus = buildStatus,
        bldSize = size,
        bldClosureSize = closureSize,
        bldReleaseName = releaseName,
        bldKeep = keep,
        bldNotificationPendingSince = pendingSince
      }

hydraNotification :: Gen HydraNotification
hydraNotification =
  Gen.choice
    [ HydraEvalAdded <$> jobsetId <*> jobsetEvalId,
      HydraEvalStarted <$> jobsetId,
      HydraEvalCached <$> jobsetId <*> jobsetEvalId,
      HydraEvalFailed <$> jobsetId
    ]

jobsetId :: Gen JobsetId
jobsetId = JobsetId <$> genId

jobsetEvalId :: Gen JobsetEvalId
jobsetEvalId = JobsetEvalId <$> genId

buildId :: Gen BuildId
buildId = BuildId <$> genId

genId :: Gen Int64
genId = Gen.int64 (Range.linear 0 maxBound)
