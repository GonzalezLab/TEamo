
restart_final_pipeline <- function(fileNames, teLibs, modal, mchStatus) {
  if(file.exists(fileNames$teFinishLog)){
    warning("Trying to restart a final inspection when the library has already been re-named and added to the database")
    if(modal) {
      showModal(modalDialog(
        title = "TE library already renamed and added to database!"
        , tags$p("You cannot undo this. Please select another genome to do manual curation.")
        , footer = modalButton("Close")
      ))
    }
    mchStatus("mchInput")
    return(invisible(FALSE))
  }
  c(
    fileNames$teFinalMchDir
  ) %>%
    unlink(recursive = TRUE)
  
  loadLibs(fileNames, teLibs)
  message("Final pipeline restarted")
  TRUE
}

run_final_pipeline <- function(fileNames, nCores, modal, dbFile){
  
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
    , dbFile = dbFile
  )
}

join_curated_libraries <- function(completeRecovered, standbyLib, incompleteRecovered, finalLib, logFile, modal){
  if (file.exists(logFile)) {
    warning("Curated libraries already joined, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    modalSpinner(
      title = "Joining curated libraries"
      , close = FALSE
    )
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
    modalSpinner(
      title = "Renaming sequences"
      , close = FALSE
    )
  }
  system2(
    "conda"
    , args = c(
      "run -n TEammo --no-capture-output python3"
      , "Curation_toolkit/curation_toolkit.py"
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
    modalSpinner(
      title = "Running CD-hit"
      , close = FALSE
    )
  }
  system2(
    "conda"
    , args = c(
      "run -n TEammo --no-capture-output cd-hit-est"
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
