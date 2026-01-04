
restart_standby_models <- function(fileNames, teLibs) {
  c(
    fileNames$teStandBlast
    , fileNames$teStandBlastLog
    , paste0(fileNames$te70InputDb, "*")
    , fileNames$te70Lib
    , fileNames$te70FilterLog
    , fileNames$te70FiltLib
    , fileNames$teStandBlastLog
  ) %>%
    unlink(recursive = TRUE)
  
  # restart_incomplete_models(fileNames, teLibs)
  
  loadLibs(fileNames, teLibs) #re-load libraries in the app
}