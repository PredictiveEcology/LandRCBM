
# Install SpaDES.project
if (tryCatch(packageVersion("SpaDES.project") < "0.1.1", error = function(x) TRUE)){
  install.packages("SpaDES.project", repos = "predictiveecology.r-universe.dev")
}

# Set project path
projectPath <- "~/GitHub/LandRCBM"

# Set up project
out <- SpaDES.project::setupProject(
  Restart = TRUE,
  useGit = "PredictiveEcology",
  overwrite = TRUE,
  paths = list(projectPath = projectPath,
               outputPath  = file.path(projectPath, "outputs", "LandRCBM-fireRisk_SK-small_scfm"),
               modulePath  = file.path(projectPath, "modules"),
               packagePath = file.path(projectPath, "packages"),
               inputPath   = file.path(projectPath, "inputs"),
               cachePath   = file.path(projectPath, "cache")),
  options = options(
    repos = unique(c("predictiveecology.r-universe.dev", getOption("repos"))),
    Require.cloneFrom = Sys.getenv("R_LIBS_USER"),
    spades.moduleCodeChecks = FALSE,
    spades.recoveryMode     = FALSE,
    reproducible.useMemoise = FALSE
  ),
  times = list(start = 2000, end = 2020),
  modules = c(
    "PredictiveEcology/CBM_defaults@development",
    "PredictiveEcology/CBM_dataPrep@development",
    "PredictiveEcology/CBM_core@development",
    "PredictiveEcology/LandRCBM_split3pools@development",
    "PredictiveEcology/Biomass_borealDataPrep@development",
    "PredictiveEcology/Biomass_speciesFactorial@development",
    "PredictiveEcology/Biomass_speciesParameters@development",
    "PredictiveEcology/Biomass_yieldTables@development",
    "PredictiveEcology/Biomass_regeneration@development",
    "PredictiveEcology/Biomass_core@development",
    file.path("PredictiveEcology/scfm@development/modules",
              c("scfmDataPrep",
                "scfmIgnition", "scfmEscape", "scfmSpread",
                "scfmDiagnostics")),
    "PredictiveEcology/scfm_burnProbability@development",
    "PredictiveEcology/LandRCBM_fireRisk@development"
  ),
  
  params = list(
    .globals = list(
      .plots = "png",
      .plotInterval = 10,
      sppEquivCol = "LandR",
      .studyAreaName = "SK-small",
      dataYear = 2000
    ),
    Biomass_borealDataPrep = list(
      subsetDataBiomassModel = 50
    ),
    Biomass_speciesFactorial = list(
      .plots = NULL, #"pdf",
      runExperiment = TRUE,
      factorialSize = "medium"
    ),
    Biomass_speciesParameters = list(
      standAgesForFitting = c(0, 110),
      .useCache = c(".inputObjects", "init"),
      speciesFittingApproach = "focal"
    ),
    Biomass_yieldTables = list(
      moduleNameAndBranch = "PredictiveEcology/Biomass_core@development",
      maxAge = 110,
      .useCache = "generateData"
    ),
    CBM_core = list(
      skipPrepareCBMvars = TRUE
    ),
    scfmDataPrep = list(
      targetN = 200,
      flammabilityThreshold = 0.05,
      .useParallelFireRegimePolys = FALSE,
      fireEpoch = c(1971, 2020),
      fireRegimePolysType = "FRU",
      # Default (6.25e8 m^2) exceeds the whole small study area's size, so every
      # fire regime polygon is flagged as a sliver with nothing left to merge
      # into; lower it well below the study area's size for this smoke test.
      sliverThreshold = 1e5
    ),
    scfm_burnProbability = list(
      # 300 iterations may be too low to generate realistic burn probability predictions.
      # nIterations = 300,
      .runInterval = 3
    ),
    LandRCBM_fireRisk = list(
      .runInterval = 1
    )
  ),
  
  packages = c("PredictiveEcology/LandR@development", "terra"),
  
  # Study area is near La Ronge, SK -- boreal forest
  studyAreaPolygon = LandR::randomStudyArea(
    center = terra::vect(
      data.frame(lon = -105.3, lat = 55.1),
      geom = c("lon", "lat"),
      crs = "EPSG:4326"
    ), 
    size = 3 * 10^7, seed = 7351),
  
  masterRasterTemplate = "SCANFI",
  masterRasterRes      = 240,
  
  # Set species equivalencies: avoid a bug with shore pine
  sppEquiv = LandR::sppEquivalencies_CA[!is.na(SCANFI) & SCANFI != ""],
  
  # Define disturbances
  disturbanceMeta = data.frame(
    eventID          = 1,
    name             = "Wildfire",
    sourceObjectName = "rstCurrentBurn",
    sourceDelay      = 1
  )
)

out$loadOrder <- unlist(out$modules)

initOut <- SpaDES.core::simInit2(out)
simOut <- SpaDES.core::spades(initOut)

