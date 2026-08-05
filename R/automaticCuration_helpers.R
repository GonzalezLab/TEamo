
#' Restart the automatic curation pipeline
#'
#' Removes the automatic curation directory and log, then resets the downstream
#' manual inspection by calling \code{reset_automatic_MC()}.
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
#' @seealso \code{\link{reset_automatic_MC}}
restart_automatic_curation <- function(fileNames, teLibs, modal, mchStatus) {
  c(
    fileNames$teAutoDir
    , fileNames$teAutoMchLog
    , fileNames$teCompIncompDir
    , fileNames$teComIncompLog
  ) %>%
    unlink(recursive = TRUE)
  reset_automatic_MC(fileNames, teLibs, modal, mchStatus)
  message("Automatic curation restarted")
  TRUE
}

#' Reset only the manual inspection step of automatic curation
#'
#' Removes downstream library files (kept models) and resets the temporary
#' curated library to the original automatically curated version, allowing
#' the manual inspection to be restarted without re-running MCHelper.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether modal dialogs are used (passed through to
#'   downstream helpers).
#' @param mchStatus Reactive value holding the current MCHelper pipeline status.
#'
#' @return Called for its side effects. Invisibly \code{NULL}.
#'
#' @seealso \code{\link{restart_automatic_curation}},
#'   \code{\link{restart_kept_models}}
reset_automatic_MC <- function(fileNames, teLibs, modal, mchStatus) {
  message("Restarting manual inspection of automatic curated library")
  # Remove all downstream libraries
  c(
    fileNames$teCompleteKeptDir
    , file.path(fileNames$teCompleteDir, "last_index.txt")
  ) %>%
    unlink(recursive = TRUE)
  # Create the Kept directory
  dir.create(fileNames$teCompleteKeptDir)
  # Re-set temporal library
  file.copy(fileNames$teCompleteLib, fileNames$teCompleteTmpLib, overwrite = TRUE)
  # Re-start downstream curation
  restart_kept_models(fileNames, teLibs, modal, mchStatus)
  message("MI of auto curated restarted")
  TRUE
}

#' Validate that the clean TE library file exists before running MCHelper
#'
#' Checks that the clean families FASTA file is present on disk before the
#' automatic curation pipeline is started. Throws an error if the file is
#' missing.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container (currently unused but kept
#'   for interface consistency).
#'
#' @return \code{TRUE} invisibly if the file exists.
#'
#' @seealso \code{\link{run_MCH_automatic}}
validate_raw_lib <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCleanLib)) {
    stop("Clean library input library not found")
  }
  TRUE
}
