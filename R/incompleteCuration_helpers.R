


restart_incomplete_curation <- function(fileNames, teLibs, modal, mchStatus) {
  c(
    fileNames$teIncompleteDir
  ) %>%
    unlink(recursive = TRUE)
  dir.create(fileNames$teIncompleteDir)
  file.copy(fileNames$teIncompleteLib, fileNames$teIncompleteKeptLib, overwrite = TRUE)
  reset_incomplete_MC(fileNames, teLibs, modal, mchStatus)
  message("Incomplete models curation restarted")
  TRUE
}




reset_incomplete_MC <- function(fileNames, teLibs, modal, mchStatus) {
  message("Restarting manual inspection of automatic curated library")
  # Remove all downstream libraries
  # c(
  #   fileNames$teKeptModelsLib
  #   , file.path(fileNames$teAutoDir, "last_index.txt")
  # ) %>%
  #   unlink(recursive = TRUE)
  # # Re-set temporal library
  # file.copy(fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib, overwrite = TRUE)
  # # Re-start downstream curation
  # restart_kept_models(fileNames, teLibs, modal, mchStatus)
  message("MI of auto curated restarted")
  TRUE
}