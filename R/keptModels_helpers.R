
#' Validate prerequisites before running the kept-models pipeline
#'
#' Checks that the kept models FASTA library exists and that there are no
#' sequences still pending manual review in the automatic curation step.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#'
#' @return \code{TRUE} invisibly if all preconditions are met. Throws an error
#'   otherwise.
#'
#' @seealso \code{\link{run_808080_pipeline}}
validate_complete_models <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCompleteModelsLib)) {
    stop("80-80-80 input library not found")
  }
  
  if (length(teLibs$teAutoCuratedTmp) != 0) {
    stop("There are still sequences pending manual review")
  }
  TRUE
}

#' Restart the kept-models curation step
#'
#' Removes all files generated during the kept-models pipeline (BLAST
#' outputs, assignment logs, recovered libraries, and the MI directory),
#' then cascades the restart to the final library step.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether modal dialogs are used (passed through).
#' @param mchStatus Reactive value holding the current pipeline status.
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{reset_kept_MC}}
restart_kept_models <- function(fileNames, teLibs, modal, mchStatus) {
  c(
    fileNames$teCompleteNon80OutDir #"MCH_output/Celegans/test/1_MI_MCH/2_MI_MCH/"
    , fileNames$teComplete80AssignLog # "MCH_output/Celegans/test/1_MI_MCH/assign_families.log"
    , fileNames$teComplete80BlastLog #"MCH_output/Celegans/test/1_MI_MCH/blast808080.log"
    , fileNames$teCompleteNon80MchLog #"MCH_output/Celegans/test/1_MI_MCH/mchelper_manual.log")
    , fileNames$teComplete80Lib
    , fileNames$teCompleteNon80Lib
    , fileNames$teComplete80Blast
    , fileNames$teCompleteNon80RecovLib
    , fileNames$teCompleteNon80TmpLib
    , file.path(fileNames$teCompleteKeptDir, "last_index.txt")
  ) %>%
  unlink(recursive = TRUE)
  
  reset_kept_MC(fileNames, teLibs, modal, mchStatus)
  
  message("Kept models restarted")
  TRUE
}

#' Reset only the manual inspection step of kept models
#'
#' Removes downstream final libraries and resets the temporary non-808080
#' library so manual inspection can be restarted without re-running the BLAST
#' and family-assignment steps.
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
#' @seealso \code{\link{restart_kept_models}}
reset_kept_MC <- function(fileNames, teLibs, modal, mchStatus) {
  message("Restarting manual inspection of kept models")
  # Restart complete 808080 recovered file
  file.copy(fileNames$teComplete80Lib, fileNames$teCompleteNon80RecovLib, overwrite = TRUE)
  # Re-set temporal library
  file.copy(fileNames$teCompleteNon80Lib, fileNames$teCompleteNon80TmpLib, overwrite = TRUE)
  # Remove all downstream libraries
  restart_incomplete_curation(fileNames, teLibs, modal, mchStatus)
  TRUE
}
