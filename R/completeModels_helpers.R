
validate_complete_models <- function(fileNames, teLibs) {
  if (!file.exists(fileNames$teCompleteModelsLib)) {
    stop("80-80-80 input library not found")
  }
  
  if (length(teLibs$teAutoCuratedTmp) != 0) {
    stop("There are still sequences pending manual review")
  }
  TRUE
}

# validate_complete_models(fileNames, teLibs)

restart_complete_models <- function(fileNames, teLibs, modal, mchStatus) {
  c(
    fileNames$te80OutDir #"MCH_output/Celegans/test/1_MI_MCH/2_MI_MCH/"
    , fileNames$te80AssignLog # "MCH_output/Celegans/test/1_MI_MCH/assign_families.log"
    , fileNames$te80BlastLog #"MCH_output/Celegans/test/1_MI_MCH/blast808080.log"
    , fileNames$te80MchLog #"MCH_output/Celegans/test/1_MI_MCH/mchelper_manual.log")
    , fileNames$te80Lib
    , fileNames$teNon80TmpLib
    , fileNames$te80Blast
    , fileNames$te80RecovLib
    , fileNames$teNon80Lib
    , fileNames$teStandbyLib
  ) %>%
  unlink(recursive = TRUE)
  
  restart_standby_models(fileNames, teLibs)
  
  message("Complete models restarted")
  TRUE
}