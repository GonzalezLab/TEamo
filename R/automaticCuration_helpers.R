
restart_automatic_curation <- function(fileNames, teLibs) {
  c(
    fileNames$teAutoDir
    , fileNames$teAutoMchLog
  ) %>%
    unlink(recursive = TRUE)
  restart_complete_models(fileNames, teLibs)
}

validate_raw_lib <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCleanLib)) {
    stop("Clean library input library not found")
  }
  TRUE
}

run_automatic_curation_pipeline <- function(fileNames, teLibs, buscoLib, params) {
  
  message("Running Automatic curation pipeline")
  
  ## 1. Automatic MCH
  run_MCH_automatic(
    libPath = fileNames$teCleanLib
    , genome = fileNames$teGenome
    , outDir = fileNames$teAutoDir
    , cores = params$cores #input$teAutoCores
    , logFile = fileNames$teAutoMchLog
    , buscoLib = buscoLib #paste0("./data/BUSCO_libs/", input$teBuscoLib)
  )
  
  
  ## 2. MI module
  run_MCH_MI(
    libPath = fileNames$teAutoCuratedLib
    , genome = fileNames$teGenome
    , outDir = fileNames$teAutoMiDir
    , cores = params$cores
    , logFile = fileNames$teAutoMiLog
  )
  
  file.copy(fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib)
  
  ## 4. Reload libs
  loadLibs(fileNames, teLibs)
  
  invisible(TRUE)
}
