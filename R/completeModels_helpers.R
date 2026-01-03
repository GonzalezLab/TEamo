
validate_complete_models <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$te80InputLib)) {
    stop("80-80-80 input library not found")
  }
  
  if (length(teLibs$teAutoCuratedTmp) != 0) {
    stop("There are still sequences pending manual review")
  }
  
  TRUE
}


run_complete_models_pipeline <- function(fileNames, teLibs, params) {
  
  message("Running completeModels pipeline")
  
  ## 1. Blast
  run_blast_complete_models(
    query   = fileNames$te80InputLib,
    db      = fileNames$teGenomeDb,
    cores   = params$cores,
    logFile = fileNames$te80BlastLog
  )
  
  ## 2. Assign families
  run_assign_families_complete(
    strain  = params$strain,
    lib     = fileNames$te80InputLib,
    blast   = fileNames$te80Blast,
    logFile = fileNames$te80AssignLog
  )
  
  ## 3. MCHelper
  run_mchelper_complete(
    lib     = fileNames$te80InputLib,
    genome  = fileNames$teGenome,
    outDir  = fileNames$te80OutDir,
    cores   = params$cores
  )
  
  ## 4. Reload libs
  loadLibs(fileNames, teLibs)
  
  invisible(TRUE)
}

## Small helpers, one per tool ----


run_blast_complete_models <- function(query, db, cores, logFile) {
  if (file.exists(logFile)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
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
    ),
    stdout = logFile,
    stderr = logFile,
    wait = TRUE
  )
  
  invisible(TRUE)
}
