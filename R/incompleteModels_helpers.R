
restart_incomplete_models <- function(fileNames, teLibs) {
  c(
    paste0(fileNames$teIncompleteOutDir, "/*incomplete_*808080*")
    , fileNames$teIncompleteAssignLog
    , fileNames$teIncompleteMiDir
    , fileNames$teIncompleteNon80Log
    , fileNames$teIncompleteBlast
    , fileNames$teIncompleteBlastLog
  ) %>%
    unlink(recursive = TRUE)
  
  # restart_standby_models(fileNames, teLibs)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
}
