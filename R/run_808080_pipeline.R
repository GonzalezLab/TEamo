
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
  
  strain <- teLib %>% strsplit(split = "/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
  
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
    showModal(modalDialog(
      title = paste("Running Manual inspection of non 80 80 80 Incomplete Models")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("You can close this message and press button again to check.")
      )
      , footer = modalButton("Close")
    ))
  }
  run_MCH_MI(
    libPath = non80Lib
    , genome = fileNames$teGenome
    , outDir = miDir
    , cores = cores
    , logFile = mchLog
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
    showModal(modalDialog(
      title = paste("Running Blast 80 80 80 for Incomplete Models")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Please wait")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  system2(
    "conda",
    args = c(
      "run", "-n", "MCHelper", "--no-capture-output",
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
    showModal(modalDialog(
      title = paste("Assigning families to consensus...")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Please wait")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  system2(
    "conda"
    , args = c(
      "run"
      , "-n", "MCHelper"
      , "--no-capture-output"
      , "python3", "mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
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

