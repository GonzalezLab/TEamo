
restart_automatic_curation <- function(fileNames, teLibs) {
  c(
    fileNames$teAutoDir
    , fileNames$teAutoMchLog
  ) %>%
    unlink(recursive = TRUE)
  reset_manual_inspection(fileNames, teLibs)
}

reset_manual_inspection <- function(fileNames, teLibs) {
  message("Restarting manual inspection of automatic curated library")
  # Remove all downstream libraries
  c(
    fileNames$teCompleteModelsLib
    , fileNames$teStandbyLib
    , fileNames$teIncompleteModelsLib
  ) %>%
    unlink(recursive = TRUE)
  # Re-set temporal library
  file.copy(fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib, overwrite = TRUE)
  # Re-start downstream curation
  restart_complete_models(fileNames, teLibs)
}

validate_raw_lib <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCleanLib)) {
    stop("Clean library input library not found")
  }
  TRUE
}
