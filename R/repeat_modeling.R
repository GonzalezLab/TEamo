
validate_repeat <- function() {
  
}

run_repeat_modeling <- function(fileNames, nCores, modal = FALSE) {
  
  dir.create(fileNames$rm2Dir, recursive = TRUE)
  strain <- fileNames$teGenome
  run_heliano(
    teGenome = fileNames$teGenome
    , outDir = fileNames$helOutDir
    , nCores = nCores
    , modal = modal
  )
  
  strain <- fileNames$teGenome %>% parsePath(position = 4)
  create_db(
    teGenome = fileNames$teGenome
    , outDir = fileNames$rm2Dir
    , strain = strain
    , modal = modal
  )
  print(strain)
  rm2Log <- paste0(fileNames$rm2Dir, "/", strain, "-rmod.log")
  run_RM2(
    outDir = fileNames$rm2Dir
    , strain = strain
    , nCores = nCores
    , modal = modal
    , logFile = rm2Log
  )
  
}


#' Run Heliano for helitron discovery
#'
#' Executes Heliano with default parameters on the entire genome assembly 
#' for helitron-like element discovery and enrichment.
#'
#' The function runs two steps:
#' 1. heliano - identifies helitron candidates
#' 2. heliano_cons - generates consensus sequences
#' 
#' Results are automatically tagged with #CLASSII/HELITRON classification
#' and appended to the RM2-Heliano-families.fa file.
#'
#' @param teGenome Path to genome assembly file
#' @param outDir Output directory for Heliano results
#' @param nCores Number of CPU cores to use
#' @param modal Whether to show modal dialogs
#' @param logFile Path to log file for output
#' @return FALSE if already executed, otherwise runs asynchronously
run_heliano <- function(teGenome, outDir, nCores, modal, logFile) {
  if (dir.exists(outDir)) {
    warning("Heliano already executed, skipping")
    return(invisible(FALSE))
  }
  
  system2(
    "heliano/bin/heliano"
    , args = c(
      "-g", teGenome
      , "-o", outDir
      , "-n", nCores
      , ">", logFile
      , "&& heliano/bin/heliano_cons"
      , "-g", teGenome
      , "-r", file.path(outDir, "RC.representative.bed")
      , "-o", paste0(outDir, "/heliano_cons")
      , "-n", nCores
      , ">>", logFile
      # Need to assign family
      , "&& sed '/^>/ s@$@#CLASSII/HELITRON@'", paste0(outDir, "/heliano_cons/RC.representative.cons.fa")
      # Send sequences to final file
      , paste0(">> ", dirname(outDir), "/RM2-Heliano-families.fa")
    )
    , wait = FALSE
  )
}


#' Create database for RepeatModeler2
#'
#' Builds the required database using BuildDatabase from the RepeatModeler suite.
#' This is a prerequisite step before running RepeatModeler2.
#'
#' @param teGenome Path to genome assembly file
#' @param outDir Output directory for database files
#' @param strain Strain name used for database naming
#' @param modal Whether to show modal dialogs
#' @return FALSE if database already exists, otherwise creates database
create_db <- function(teGenome, outDir, strain, modal) {
  logFile <- file.path(outDir, "buildDatabase.log")
  if(file.exists(logFile)) {
    message("Database already executed, skipping")
    return(invisible(FALSE))
  }
  #Execute RM2
  system2(
    "conda"
    , args = c(
      "run -n TEammo --no-capture-output BuildDatabase -name"
      , paste0(outDir, "/", strain)
      , teGenome
    )
    , stdout = logFile
    , wait = TRUE
  )
  message(paste0(teGenome, " database created"))
}


#' Run RepeatModeler2 for de novo repeat discovery
#'
#' Executes RepeatModeler2 with default parameters on the entire genome assembly
#' for comprehensive de novo transposable element discovery. 
#'
#' Key parameters:
#' - Runs on entire genome (no sampling)
#' - Uses default parameters for broad repeat discovery
#' - Includes LTRStruct for improved LTR detection
#' - Uses half of available CPU cores by default
#'
#' Output is automatically appended to RM2-Heliano-families.fa file.
#'
#' @param outDir Output directory containing the database
#' @param strain Strain name (used for database naming)
#' @param nCores Number of CPU cores to use (default: half available)
#' @param modal Whether to show modal dialogs
#' @return Path to the RM2 log file (rmod.log)
run_RM2 <- function(outDir, strain, nCores, modal) {
  
  #look for a temporal run directory #this could serve as a point to re-start RM2 in the future
  tmpRm2 <- grep("RM_", fixed = TRUE, x = list.dirs(outDir, recursive = FALSE), value = TRUE)
  
  if(length(tmpRm2) > 0) {
    rmod <- list.files(tmpRm2, pattern = "rmod.log$", recursive = TRUE, full.names = TRUE)
    return(rmod)
  }
  
  system2(
    "cd"
    , args = c(
      outDir
      , "&& conda run -n TEammo --no-capture-output RepeatModeler -database"
      , strain
      , " -threads ", parallel::detectCores()/2, "-LTRStruct" #-genomeSampleSizeMax 110MB"
      , "&& cat", paste0(strain, "-families.fa") , ">> RM2-Heliano-families.fa"
    )
    , wait = FALSE)
  Sys.sleep(2)#required to wait for RM2 generate the log
  rmod <- list.files(outDir, pattern = "rmod.log$", recursive = TRUE, full.names = TRUE)[1] #select 1 which will be strain-rmod.log, but temporal could also exist.
  rmod
}
