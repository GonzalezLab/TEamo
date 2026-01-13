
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
