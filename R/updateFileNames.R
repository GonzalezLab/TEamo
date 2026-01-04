
updateFileNames <- function(fileNames, teData, selectedRow) {
  
  species <- teData[selectedRow, "Species"]
  strain <- teData[selectedRow, "Strain"]
  
  fileNames$teGenome <- teData[selectedRow, "Genome_file"]
  fileNames$teRepeatLib <- teData[selectedRow, "file_name"]
  
  ## Base folder ----
  fileNames$teOutDir <- paste("./data/MCH_output", species, strain, sep = "/") #./data/MCH_output/species/strain
  fileNames$teCleanLib <- paste0(fileNames$teOutDir, "/", strain, "-clean_families.fa") #./data/MCH_output/species/strain/strain-clean_families.fa
  fileNames$teAutoMchLog <- paste(fileNames$teOutDir, "mchelper_automatic.log", sep = "/") #./data/MCH_output/species/strain/mchelper_automatic.log
  
  ## Automatic Curation folder ----
  fileNames$teAutoDir <- paste0(fileNames$teOutDir, "/AutoCurated") #./data/MCH_output/species/strain/AutoCurated
  fileNames$teAutoMiLog <- paste(fileNames$teAutoDir, "mchelper_manual.log", sep = "/") #./data/MCH_output/species/strain/AutoCurated/mchelper_manual.log
  fileNames$teAutoCuratedLib <- paste0(fileNames$teAutoDir, "/curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/curated_sequences_NR.fa
  fileNames$teAutoCuratedTmpLib <- paste0(fileNames$teAutoDir, "/tmp_curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/tmp_curated_sequences_NR.fa
  
  ## Automatic MI folder ---- # This is the folder for MI module
  fileNames$teAutoMiDir <- paste0(fileNames$teAutoDir,"/1_MI_MCH") #./data/MCH_output/species/strain/AutoCurated/1_MI_MCH
  fileNames$teManualTrimDir <- paste0(fileNames$teAutoMiDir, "/trimming")
  
  ## Complete Models folder ----
  fileNames$teCompleteDir <- paste0(fileNames$teOutDir, "/CompleteModels")
  fileNames$teCompleteModelsLib <- paste0(fileNames$teCompleteDir, "/complete_models.fa")
  
  ## StandBy Models folder ----
  fileNames$teStandbyDir <- paste0(fileNames$teOutDir, "/StandByModels")
  fileNames$teStandbyLib <- paste0(fileNames$teStandbyDir, "/standby_sequences.fa")
  
  
  ## Incomplete Models folder ----
  fileNames$teIncompleteOutDir <- paste0(fileNames$teOutDir, "/IncompleteModels")
  fileNames$teIncompleteModelsLib <- paste0(fileNames$teIncompleteOutDir, "/incomplete_models.fa")
  
  
  
  
  fileNames$teIncompleteTrimDir <- paste0(fileNames$teIncompleteOutDir, "/trimming")
  
  
  fileNames$te80Blast <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_models_vs_allDBs.blast")
  # fileNames$teManualSplittedLib <- paste0(fileNames$teAutoMiDir, "/splitted_curated_sequences_NR.fa")
  fileNames$teManualDiscardedLib <- paste0(fileNames$teAutoMiDir, "/discarded_sequences.fa")
  
  fileNames$te80Lib <- paste0(fileNames$teAutoMiDir, "/complete_808080.fa")
  
  # fileNames$te80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080.fa")
  
  fileNames$teNon80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_non808080.fa")
  fileNames$teNon80TmpLib <- paste0(fileNames$teAutoMiDir, "/tmp_non808080.fa")
  
  fileNames$te80OutDir <- gsub(fileNames$teNon80Lib, pattern = "complete_non808080.fa", replacement = "2_MI_MCH")
  fileNames$te80TrimDir <- paste0(fileNames$te80OutDir, "/trimming")
  fileNames$te80RecovLib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080_recovered.fa")
  
  
  fileNames$te80BlastLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "blast808080.log")
  fileNames$te80AssignLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "assign_families.log")
  fileNames$te80MchLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "mchelper_manual.log")
  
  fileNames$te70InputDb <- gsub(pattern = "standby_sequences.fa", replacement = "allDatabases.clustered_merged.fa", x = fileNames$teStandbyLib)
  fileNames$te70Lib <- gsub(pattern = "standby_sequences.fa", replacement = "standby_707070.fa", x = fileNames$teStandbyLib)
  fileNames$te70FilterLog <- gsub(fileNames$te70Lib, pattern = "standby_707070.fa", replacement = "707070_filter.log")
  fileNames$teStandBlast <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = paste0("standby", "_vs_allDBs.blast"))
  fileNames$teStandBlastLog <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = "blast707070.log")
  
  fileNames$teIncompleteNon80 <- gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "incomplete_non808080.fa")
  fileNames$teIncompleteNewfam <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH/incomplete_newfam.fa")
  fileNames$teIncompleteRecovLib <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "incomplete_808080_recovered.fa")
  fileNames$teIncompleteNon80Tmp <- gsub(pattern = "incomplete_newfam.fa", replacement = "tmp_incomplete_non808080.fa", fileNames$teIncompleteNewfam)
  
  fileNames$te70FiltLib <- gsub(pattern = "standby_707070.fa", replacement = "standby_707070_filtered.fa",fileNames$te70Lib)
  
  fileNames$teFinalMchDir <- paste0(fileNames$teOutDir, "/MCH_final")
  fileNames$teFinalNR <- paste0(fileNames$teFinalMchDir, "/final_curated_NR.fa")
  
  fileNames$teFinalRenamed <- paste0(fileNames$teOutDir, "/", species, "_", strain, "_curated-TE-library.fa")
  fileNames
}
