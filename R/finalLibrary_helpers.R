
#' Restart the final library curation step
#'
#' Removes the final library directory and reloads all TE libraries. Refuses
#' to restart if the curation has already been finished and the library added
#' to the global database (i.e. the finish log exists).
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether to display a modal dialog when restart is not
#'   possible.
#' @param mchStatus Reactive value holding the current pipeline status (updated
#'   on premature exit).
#'
#' @return \code{TRUE} invisibly on success; \code{FALSE} invisibly if the
#'   curation is already finished.
#'
#' @seealso \code{\link{run_final_pipeline}}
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

#' Run the final library assembly pipeline
#'
#' Orchestrates the final curation step by: (1) joining the curated libraries
#' (complete, standby, and incomplete recovered), (2) renaming duplicated IDs,
#' (3) running CD-HIT to produce a non-redundant library, and (4) running the
#' MCHelper TE-Aid manual inspection module.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param nCores Integer. Number of CPU cores to use.
#' @param modal Logical. Whether to show modal spinners during long steps.
#' @param dbFile Character string. Path to the BLAST reference database.
#'
#' @return Called for its side effects. Invisibly \code{NULL}.
#'
#' @seealso \code{\link{join_curated_libraries}}, \code{\link{rename_lib}},
#'   \code{\link{run_cd_hit}}, \code{\link{run_MCH_MI}}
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

#' Concatenate the three curated TE libraries into one FASTA file
#'
#' Uses \code{cat} to join the complete-recovered, standby-707070-filtered,
#' and incomplete-recovered libraries. Skips execution if the log file already
#' exists (idempotent).
#'
#' @param completeRecovered Character string. Path to
#'   \code{complete_808080_recovered.fa}.
#' @param standbyLib Character string. Path to
#'   \code{standby_707070_filtered.fa}.
#' @param incompleteRecovered Character string. Path to
#'   \code{incomplete_808080_recovered.fa}.
#' @param finalLib Character string. Output path for the joined library.
#' @param logFile Character string. Path for the log file.
#' @param modal Logical. Whether to show a modal spinner.
#'
#' @return \code{FALSE} invisibly if already done; otherwise runs the command
#'   and returns \code{NULL}.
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

#' Rename duplicated sequence IDs in a TE library
#'
#' Calls the \code{rename_duplicates} module of the Curation Toolkit to
#' ensure all sequence IDs in the library are unique. Skips execution if the
#' log file already exists (idempotent).
#'
#' @param libFile Character string. Input FASTA library path.
#' @param renameFile Character string. Output FASTA path with renamed IDs.
#' @param logFile Character string. Path for the log file.
#' @param modal Logical. Whether to show a modal spinner.
#'
#' @return \code{FALSE} invisibly if already done; otherwise runs the command.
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


#' Cluster a TE library with CD-HIT-EST
#'
#' Runs \code{cd-hit-est} with standard TEammo parameters
#' (\code{-c 0.95 -aS 0.98}) to produce a non-redundant TE library.
#' Skips execution if the log file already exists (idempotent).
#'
#' @param libFile Character string. Input FASTA library path.
#' @param nrFile Character string. Output non-redundant FASTA path.
#' @param nCores Integer. Number of CPU threads for CD-HIT.
#' @param logFile Character string. Path for the log file.
#' @param modal Logical. Whether to show a modal spinner.
#'
#' @return \code{FALSE} invisibly if already done; otherwise runs the command.
#'
#' @seealso \code{\link{run_final_pipeline}}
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
