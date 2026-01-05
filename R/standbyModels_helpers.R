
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
    cores
) {
  
  message("=== Running standby pipeline ===")
  
  grow_database(
    libFile = libFile
    , dbFile = fileNames$teMchDb
    , newDbFile = fileNames$te70InputDb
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



