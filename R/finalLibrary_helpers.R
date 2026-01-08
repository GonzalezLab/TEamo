
restart_final_pipeline <- function(fileNames, teLibs) {
  c(
    fileNames$teFinalMchDir
  ) %>%
    unlink(recursive = TRUE)
  
  loadLibs(fileNames, teLibs)
  message("Final pipeline restarted")
}

run_final_pipeline <- function(fileNames, nCores, modal){
  
  dir.create(fileNames$teFinalMchDir)
  
  join_curated_libraries(
    completeRecovered = fileNames$te80RecovLib
    , standbyLib = fileNames$te70FiltLib
    , incompleteRecovered = fileNames$teIncompleteRecovLib
    , finalLib = fileNames$teFinalJoin
    , logFile = fileNames$teFinalJoinLog
    , modal = modal
  )
  
  rename_lib(
    libFile = fileNames$teFinalJoin
    , renameFile = fileNames$teFinalJoinRename
    , logFile = fileNames$teFinalRenameLog
    , modal = modal
  )
  
  run_cd_hit(
    libFile = fileNames$teFinalJoinRename
    , nrFile = fileNames$teFinalNR
    , nCores = nCores
    , logFile = fileNames$teFinalCdhitLog
    , modal = modal
  )
  if(modal)removeModal()
  run_MCH_MI(
    libPath = fileNames$teFinalNR
    , genome = fileNames$teGenome
    , outDir = fileNames$teFinalMiDir
    , cores = nCores
    , logFile = fileNames$teFinalMchLog
  )
}

join_curated_libraries <- function(completeRecovered, standbyLib, incompleteRecovered, finalLib, logFile, modal){
  if (file.exists(logFile)) {
    warning("Curated libraries already joined, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    showModal(modalDialog(
      title = paste("Joining curated libraries")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      )
      , footer = NULL
    ))
  }
  system2("cat"
          , args = c(completeRecovered, standbyLib, incompleteRecovered)
          , stdout = finalLib
          , stderr = logFile
  )
  message("Curated libraries joined")
}

rename_lib <- function(libFile, renameFile, logFile, modal){
  if (file.exists(logFile)) {
    warning("Final lib already renamed, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    showModal(modalDialog(
      title = paste("Renaming sequences")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      )
      , footer = NULL
    ))
  }
  system2(
    "conda"
    , args = c(
      "run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
      , "rename_duplicates"
      , libFile
      , renameFile
    )
    , stdout = logFile
    , stderr = logFile
  )
  message("Library renamed")
}


run_cd_hit <- function(libFile, nrFile, nCores, logFile, modal) {
  if (file.exists(logFile)) {
    warning("Final lib already clustered, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    showModal(modalDialog(
      title = paste("Running CD-hit")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      )
      , footer = NULL
    ))
  }
  system2(
    "conda"
    , args = c(
      "run -n MCHelper --no-capture-output cd-hit-est"
      ,"-i", libFile
      , "-o", nrFile
      , "-c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -M 0 -d 0"
      , "-T", nCores
    )
    , stdout = logFile
    , stderr = logFile
  )
  message("CD-hit executed")
}
