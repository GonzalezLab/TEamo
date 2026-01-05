
restart_standby_models <- function(fileNames, teLibs) {
  c(
    fileNames$teStandBlast
    , fileNames$teStandBlastLog
    , paste0(fileNames$te70InputDb, "*")
    , fileNames$te70Lib
    , fileNames$te70FilterLog
    , fileNames$te70FiltLib
    , fileNames$teStandBlastLog
  ) %>%
    unlink(recursive = TRUE)
  
  # restart_incomplete_models(fileNames, teLibs)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
}

run_standby_pipeline <- function(
    libFile,
    # dbFile,
    fileNames,
    blastFile,
    blastLog,
    filteredLib,
    genome,
    nCores
) {
  
  message("=== Running standby pipeline ===")
  
  grow_database(
    libFile = libFile
    , dbFile = fileNames$teMchDb
    , newDbFile = fileNames$te70InputDb
  )
  
  run_blast_707070(
    query = fileNames$teStandbyLib
    , dbFile = fileNames$te70InputDb
    , cores = nCores
    , blastFile = fileNames$teStandBlast
    , blastLog = fileNames$teStandBlastLog
  )
  
  filter_70(
    blastFile  = blastFile,
    teLib      = teLib,
    outLib     = filteredLib
  )
  
  message("=== Standby pipeline completed ===")
  
  invisible(TRUE)
}

grow_database <- function(libFile, dbFile, newDbFile, modal = FALSE) {
  
  message("Growing BLAST database")
  if(modal) {
    showModal(modalDialog(
      title = paste("Adding high confidence model to database")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Creating and indexing the growed database")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  # 1. Grow database
  system(paste("cat", libFile, dbFile, ">", newDbFile))
  
  # 2. Indexar base de datos
  system2(
    "conda"
    , args = c(
      "run -n MCHelper makeblastdb -in"
      , newDbFile
      , "-dbtype nucl"
    )
  )
  if(modal) removeModal()
  invisible(TRUE)
}

run_blast_707070 <- function(
    query,
    dbFile,
    blastFile,
    blastLog,
    cores
    , modal = FALSE
) {
  
  message("Running BLAST 70-70-70")
  if(modal) {
    showModal(modalDialog(
      title = paste("Running blast on StandBy models")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Running blast with 707070 rule")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  
  system2(
    "conda",
    args = c(
      "run"
      , "-n", "MCHelper"
      , "--no-capture-output"
      , "blastn"
      ,"-query", query
      ,"-db", fileNames$te70InputDb
      , "-num_threads", cores
      , "-outfmt 6 -qcov_hsp_perc 70 -perc_identity 70 -max_hsps 1"
      , "-out", blastFile
    )
    , stdout = blastLog
    , stderr = blastLog
    , wait = TRUE
  )
  if(modal) removeModal()
  invisible(TRUE)
}


