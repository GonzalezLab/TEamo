
run_808080_pipeline <- function(teLib, fileNames, teLibs, cores, dbFile, blastFile, blastLog, assignLog, non80Lib, miDir, mchLog, tmpLib, modal = FALSE) {
  
  message("Running completeModels pipeline")
  
  ## 1. Blast
  run_808080_blast(
    query   = teLib,
    db      = dbFile,
    cores   = cores,
    logFile = blastLog
    , blastFile = blastFile
    , modal = modal
  )
  
  strain <- teLib %>% strsplit(split = "/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
  
  ## 2. Assign families
  run_assign_families(
    strain  = strain,
    libPath     = teLib,
    blastFile   = blastFile,
    logFile = assignLog
    , modal = modal
  )
  
  ## 3. MCHelper
  if(modal){
    # Prevent showing modal when MI has already finished
    if(file.exists(mchLog)) {
      message("Log file exists")
      if(tail(readLines(mchLog), 1) == "MCHelper with TE-Aid successfully run"){
        message("MI has finished")
        return(invisible(TRUE))
      }
    }
    # modalSpinner(
    #   title = "Running Manual inspection of non 80 80 80 models"
    #   , text = "You can close this message and press button again to check."
    #   , close = TRUE
    # )
  }
  run_MCH_MI(
    libPath = non80Lib
    , genome = fileNames$teGenome
    , outDir = miDir
    , cores = cores
    , logFile = mchLog
    , dbFile = dbFile
  )
  file.copy(non80Lib, tmpLib)
  ## 4. Reload libs
  loadLibs(fileNames, teLibs)
  
  invisible(TRUE)
}

## Small helpers, one per tool ----


run_808080_blast <- function(query, db, cores, logFile, blastFile, modal) {
  if (file.exists(logFile)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    modalSpinner(
      title = paste("Running Blast 80 80 80 for ", query)
      , text = "Please wait"
      , close = FALSE
    )
  }
  system2(
    "conda",
    args = c(
      "run -n TEammo --no-capture-output",
      "blastn",
      "-query", query,
      "-db", db,
      "-num_threads", cores,
      "-outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1"
      , "-out", blastFile
    ),
    stdout = logFile,
    stderr = logFile,
    wait = TRUE
  )
  if(modal) removeModal()
  invisible(TRUE)
}

run_assign_families <- function(strain, libPath, blastFile, logFile, modal) {
  if (file.exists(logFile)) {
    warning("Families already assign, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    modalSpinner(
      title = paste("Assigning families to", libPath)
      , text = "Please wait"
      , close = FALSE
    )
  }
  system2(
    "conda"
    , args = c(
      "run"
      , "-n", "TEammo"
      , "--no-capture-output"
      , "python3"
      , "Curation_toolkit/curation_toolkit.py"
      , "assign_families" #curation toolkit module
      , strain #strainID
      , libPath #complete TE library
      , blastFile #blast result
      , gsub(libPath, pattern = "_models.fa", replacement = "") # output files prefix
    )
    , stdout = logFile
    , stderr = logFile
    , wait = TRUE
  )
  if(modal) removeModal()
  invisible(TRUE)
}

