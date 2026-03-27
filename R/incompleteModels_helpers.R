
#' Restart the incomplete-models curation step
#'
#' Removes all files generated during the incomplete-models pipeline (BLAST
#' outputs, assignment log, MI directory, and non-808080 library), reloads
#' all TE libraries, and cascades the restart to the final library step.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether modal dialogs are used (passed through).
#' @param mchStatus Reactive value holding the current pipeline status.
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{restart_final_pipeline}}
restart_incomplete_models <- function(fileNames, teLibs, modal, mchStatus) {
  c(
    paste0(fileNames$teIncompleteOutDir, "/*incomplete_*808080*")
    , fileNames$teIncompleteAssignLog
    , fileNames$teIncompleteMiDir
    , fileNames$teIncompleteNon80Log
    , fileNames$teIncompleteBlast
    , fileNames$teIncompleteBlastLog
  ) %>%
    unlink(recursive = TRUE)
  
  restart_final_pipeline(fileNames, teLibs, modal, mchStatus)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
  message("Incomplete models restarted")
  TRUE
}

#' Reset only the manual inspection step of incomplete models
#'
#' Removes downstream final-library files and resets the temporary non-808080
#' library so manual inspection can be restarted without re-running BLAST and
#' family-assignment steps.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether modal dialogs are used (passed through to
#'   downstream helpers).
#' @param mchStatus Reactive value holding the current MCHelper pipeline status.
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{restart_incomplete_models}}
reset_incomplete_MC <- function(fileNames, teLibs, modal, mchStatus) {
  message("Restarting manual inspection of incomplete models")
  # Remove all downstream libraries; abort if restart was refused
  ok <- restart_final_pipeline(fileNames, teLibs, modal, mchStatus)
  if (!isTRUE(ok)) return(invisible(FALSE))
  # Restart incomplete 808080 recovered file
  file.copy(fileNames$teIncomplete80, fileNames$teIncompleteRecovLib, overwrite = TRUE)
  # Re-set temporal library
  file.copy(fileNames$teIncompleteNon80, fileNames$teIncompleteNon80Tmp, overwrite = TRUE)
  TRUE
}
