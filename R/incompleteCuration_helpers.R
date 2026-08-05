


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
  message("Restarting MI of incomplete models")
  # Remove all downstream libraries
  c(
    fileNames$teIncompleteNon80RecovLib
    , file.path(fileNames$teIncompleteDir, "last_index.txt")
    , file.path(fileNames$teIncompleteNon80OutDir, "discarded_sequences.fa")
  ) %>%
    unlink(recursive = TRUE)
  # Re-set the recovered library
  file.copy(fileNames$teIncomplete80Lib, fileNames$teIncompleteNon80RecovLib, overwrite = TRUE)
  # Re-set the temporal library
  file.copy(fileNames$teIncompleteNon80Lib, fileNames$teIncompleteNon80TmpLib, overwrite = TRUE)
  # Re-start downstream curation
  restart_final_pipeline(fileNames, teLibs, modal, mchStatus)
  message("MI of incomplete models restarted")
  TRUE
}


skip_incomplete_MC <- function(fileNames, teLibs, modal, mchStatus) {
  message("Skipping Incomplete MC")
  # Create an empty temporal lib file to continue with the pipeline one
  file.create(fileNames$teIncompleteNon80TmpLib)
  # Create a log file to record the skip
  writeLines(text = "The user manually skipped the incomplete MC", con = file.path(fileNames$teIncompleteDir, "incomplete_skipped.log"))
  return(TRUE)
}
