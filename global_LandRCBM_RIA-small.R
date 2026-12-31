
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
               outputPath  = file.path(projectPath, "outputs", "LandRCBM_RIA-small"),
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
  times = list(start = 2020, end = 2022),
  modules = c(
    "PredictiveEcology/CBM_defaults@development",
    "PredictiveEcology/CBM_dataPrep@development",
    "PredictiveEcology/CBM_core@development",
    "PredictiveEcology/LandRCBM_split3pools@development",
    "PredictiveEcology/Biomass_borealDataPrep@development",
    "PredictiveEcology/Biomass_speciesFactorial@development",
    "PredictiveEcology/Biomass_speciesParameters@development",
    "PredictiveEcology/Biomass_yieldTables@development",
    "PredictiveEcology/Biomass_core@development"
  ),
  
  params = list(
    .globals = list(
      .plots = "png",
      .plotInterval = 10,
      sppEquivCol = "LandR",
      .studyAreaName = "RIA-small",
      dataYear = 2020
    ),
    Biomass_borealDataPrep = list(
      subsetDataBiomassModel = 50
    ),
    Biomass_yieldTables = list(
      moduleNameAndBranch = "PredictiveEcology/Biomass_core@development",
      maxAge = 200,
      .useCache = "generateData"
    ),
    Biomass_speciesParameters = list(
      standAgesForFitting = c(0, 110),
      .useCache = c(".inputObjects", "init"),
      speciesFittingApproach = "focal"
    ),
    Biomass_core = list(
      .plots = NA
    ),
    CBM_core = list(
      skipPrepareCBMvars = TRUE
    )
  ),
  
  packages = c("reproducible", "googledrive", "sf", "PredictiveEcology/LandR@development"),
  
  # Study area is a small area in the RIA
  studyAreaPolygon = {
    reproducible::prepInputs(
      url = "https://drive.google.com/file/d/1LxacDOobTrRUppamkGgVAUFIxNT4iiHU",
      destinationPath = paths$inputPath,
      fun = sf::st_read(targetFile, quiet = TRUE)
    ) |> 
      subset(TSA_NUMBER %in% c("08", "16", "24", "40", "41")) |> 
      sf::st_union() |> sf::st_as_sf() |>
      sf::st_crop(c(xmin = 1000000, xmax = 1200000, ymin = 1100000, ymax = 1300000))
  },
  masterRasterTemplate = "SCANFI",
  masterRasterRes      = 240,
  
  # Set species equivalencies
  sppEquiv = LandR::sppEquivalencies_CA[!is.na(SCANFI) & SCANFI != ""]
)

out$loadOrder <- unlist(out$modules)

initOut <- SpaDES.core::simInit2(out)
simOut <- SpaDES.core::spades(initOut)

