
validate_complete_models <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCompleteModelsLib)) {
    stop("80-80-80 input library not found")
  }
  
  if (length(teLibs$teAutoCuratedTmp) != 0) {
    stop("There are still sequences pending manual review")
  }
  TRUE
}

# validate_complete_models(fileNames, teLibs)

restart_complete_models <- function(fileNames, teLibs) {
  c(
    fileNames$te80OutDir #"MCH_output/Celegans/test/1_MI_MCH/2_MI_MCH/"
    , fileNames$te80AssignLog # "MCH_output/Celegans/test/1_MI_MCH/assign_families.log"
    , fileNames$te80BlastLog #"MCH_output/Celegans/test/1_MI_MCH/blast808080.log"
    , fileNames$te80MchLog #"MCH_output/Celegans/test/1_MI_MCH/mchelper_manual.log")
    , fileNames$te80Lib
    , fileNames$teNon80TmpLib
    , fileNames$te80Blast
    , fileNames$te80RecovLib
    , fileNames$teNon80Lib
    , fileNames$teStandbyLib
  ) %>%
  unlink(recursive = TRUE)
  
  restart_standby_models(fileNames, teLibs)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
}

run_complete_models_pipeline <- function(fileNames, teLibs, cores) {
  
  message("Running completeModels pipeline")
  
  ## 1. Blast
  run_blast_complete_models(
    query   = fileNames$teCompleteModelsLib,
    db      = fileNames$teMchDb,
    cores   = params$cores,
    logFile = fileNames$te80BlastLog
    , blastFile = fileNames$te80Blast
  )
  
  strain <- fileNames$teCompleteModelsLib %>% strsplit(split = "/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
  
  ## 2. Assign families
  run_assign_families_complete(
    strain  = strain,
    libPath     = fileNames$teCompleteModelsLib,
    blastFile   = fileNames$te80Blast,
    logFile = fileNames$te80AssignLog
  )
  
  ## 3. MCHelper
  showModal(modalDialog(
    title = paste("Running Manual inspection of non 80 80 80 Complete Models")
    , tags$div(
      style = "text-align: center;",
      icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      tags$p("You can close this message and press button again to check.")
    )
    , footer = modalButton("Close")
  ))
  run_MCH_MI(
    libPath = fileNames$teNon80Lib
    , genome = fileNames$teGenome
    , outDir = fileNames$te80OutDir
    , cores = cores
    , logFile = fileNames$te80MchLog
  )
  file.copy(fileNames$teNon80Lib, fileNames$teNon80TmpLib)
  ## 4. Reload libs
  loadLibs(fileNames, teLibs)
  
  invisible(TRUE)
}

## Small helpers, one per tool ----


run_blast_complete_models <- function(query, db, cores, logFile, blastFile) {
  if (file.exists(logFile)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
  showModal(modalDialog(
    title = paste("Running Blast 80 80 80 for Complete Models")
    , tags$div(
      style = "text-align: center;",
      icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      tags$p("Please wait")
    )
    , footer = NULL
    , easyClose = FALSE
  ))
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
  removeModal()
  invisible(TRUE)
}

run_assign_families_complete <- function(strain, libPath, blastFile, logFile) {
  if (file.exists(logFile)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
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
      , gsub(libPath, pattern = "complete_models.fa", replacement = "complete") # output files prefix
    )
    , stdout = logFile
    , stderr = logFile
    , wait = TRUE
  )
  removeModal()
  invisible(TRUE)
}
