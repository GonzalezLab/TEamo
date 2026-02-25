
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
  
  restart_final_pipeline(fileNames, teLibs)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
  message("Incomplete models restarted")
  TRUE
}
