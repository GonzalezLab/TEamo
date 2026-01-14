
updateFileNames <- function(fileNames, teData, selectedRow) {
  
  species <- teData[selectedRow, "Species"]
  strain <- teData[selectedRow, "Strain"]
  
  fileNames$teBase <- file.path("./data", species, strain, "/")
  
  fileNames$teGenome <- teData[selectedRow, "Genome_file"]
  fileNames$teRepeatLib <- teData[selectedRow, "Raw_file"]
  
  ## Repeat Modelling folder ----
  fileNames$rm2Dir <- file.path(fileNames$teBase, "RM2_output")
  fileNames$helOutDir <- paste0(fileNames$rm2Dir, "/heliano")
  
  
  ## Base folder ----
  fileNames$teOutDir <- file.path(fileNames$teBase, "MCH_output") #./data/MCH_output/species/strain
  fileNames$teCleanLib <- paste0(fileNames$teOutDir, "/", strain, "-clean_families.fa") #./data/MCH_output/species/strain/strain-clean_families.fa
  fileNames$teAutoMchLog <- paste(fileNames$teOutDir, "mchelper_automatic.log", sep = "/") #./data/MCH_output/species/strain/mchelper_automatic.log
  
  ## Automatic Curation folder ----
  fileNames$teAutoDir <- paste0(fileNames$teOutDir, "/AutoCurated") #./data/MCH_output/species/strain/AutoCurated
  fileNames$teAutoMiLog <- paste(fileNames$teAutoDir, "mchelper_manual.log", sep = "/") #./data/MCH_output/species/strain/AutoCurated/mchelper_manual.log
  fileNames$teAutoCuratedLib <- paste0(fileNames$teAutoDir, "/curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/curated_sequences_NR.fa
  fileNames$teAutoCuratedTmpLib <- paste0(fileNames$teAutoDir, "/tmp_curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/tmp_curated_sequences_NR.fa
  
  ## Automatic MI folder ---- # This is the folder for MI module
  fileNames$teAutoMiDir <- paste0(fileNames$teAutoDir,"/MI_MCH") #./data/MCH_output/species/strain/AutoCurated/MI_MCH
  fileNames$teManualTrimDir <- paste0(fileNames$teAutoMiDir, "/trimming")
  
  ## Complete Models folder ----
  fileNames$teCompleteDir <- paste0(fileNames$teOutDir, "/CompleteModels")
  fileNames$teCompleteModelsLib <- paste0(fileNames$teCompleteDir, "/complete_models.fa")
  fileNames$te80OutDir <- paste0(fileNames$teCompleteDir, "/MI_MCH")
  fileNames$te80TrimDir <- paste0(fileNames$te80OutDir, "/trimming")
  fileNames$te80RecovLib <- paste0(fileNames$teCompleteDir, "/complete_808080_recovered.fa")
  fileNames$teNon80TmpLib <- paste0(fileNames$teCompleteDir, "/tmp_non808080.fa")
  fileNames$te80Lib <- paste0(fileNames$teCompleteDir, "/complete_808080.fa")
  
  ## StandBy Models folder ----
  fileNames$teStandbyDir <- paste0(fileNames$teOutDir, "/StandByModels")
  fileNames$teStandbyLib <- paste0(fileNames$teStandbyDir, "/standby_sequences.fa")
  fileNames$teStandBlastLog <- paste0(fileNames$teStandbyDir, "/standby_blast707070.log")
  fileNames$teStandBlast <- paste0(fileNames$teStandbyDir, "/standby_vs_allDBs.blast")
  
  
  ## Incomplete Models folder ----
  fileNames$teIncompleteOutDir <- paste0(fileNames$teOutDir, "/IncompleteModels")
  fileNames$teIncompleteModelsLib <- paste0(fileNames$teIncompleteOutDir, "/incomplete_models.fa")
  fileNames$teIncompleteNon80Tmp <- paste0(fileNames$teIncompleteOutDir, "/tmp_incomplete_non808080.fa")
  fileNames$teIncompleteAssignLog <- paste0(fileNames$teIncompleteOutDir, "/assign_families_incomplete.log")
  fileNames$teIncompleteMiDir <- paste0(fileNames$teIncompleteOutDir, "/MI_MCH")
  fileNames$teIncompleteNon80Log <- paste0(fileNames$teIncompleteOutDir, "/mchelper_manual_incomplete.log")
  fileNames$teIncompleteRecovLib <- paste0(fileNames$teIncompleteOutDir, "/incomplete_808080_recovered.fa")
  fileNames$teIncompleteNon80 <- paste0(fileNames$teIncompleteOutDir, "/incomplete_non808080.fa")
  fileNames$teIncompleteBlast <- paste0(fileNames$teIncompleteOutDir, "/incomplete_models_vs_allDBs.blast")
  fileNames$teIncompleteBlastLog <- paste0(fileNames$teIncompleteOutDir, "/blast808080_incomplete.log")
  fileNames$teIncompleteTrimDir <- paste0(fileNames$teIncompleteMiDir, "/trimming")
  
  ## Final library folder ----
  fileNames$teFinalMchDir <- paste0(fileNames$teOutDir, "/FinalLib")
  fileNames$teFinalNR <- paste0(fileNames$teFinalMchDir, "/final_curated_NR.fa")
  fileNames$teFinalJoinLog <- paste0(x = fileNames$teFinalMchDir, "/join_libraries.log")
  fileNames$teFinalJoin <- paste0(x = fileNames$teFinalMchDir, "/final_curated_R_tmp.fa")
  fileNames$teFinalJoinRename <- paste0(fileNames$teFinalMchDir, "/final_curated_R.fa")
  fileNames$teFinalRenameLog <- paste0(fileNames$teFinalMchDir, "/rename_libraries.log")
  fileNames$teFinalCdhitLog <- paste0(fileNames$teFinalMchDir, "/cd-hit_final.log")
  fileNames$teFinalMchLog <- paste0(fileNames$teFinalMchDir, "/mchelper_manual_final.log")
  fileNames$teFinalMiDir <- paste0(fileNames$teFinalMchDir, "/MI_MCH")
  
  fileNames$teFinishLog <- paste0(fileNames$teFinalMchDir, "/finish_curation.log")
  
  fileNames$te80Blast <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_models_vs_allDBs.blast")
  # fileNames$teManualSplittedLib <- paste0(fileNames$teAutoMiDir, "/splitted_curated_sequences_NR.fa")
  fileNames$teManualDiscardedLib <- paste0(fileNames$teAutoMiDir, "/discarded_sequences.fa")
  
  
  
  fileNames$teNon80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_non808080.fa")
  
  
  fileNames$te80BlastLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "blast808080.log")
  fileNames$te80AssignLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "assign_families.log")
  fileNames$te80MchLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "mchelper_manual.log")
  
  fileNames$te70InputDb <- gsub(pattern = "standby_sequences.fa", replacement = "allDatabases.clustered_merged.fa", x = fileNames$teStandbyLib)
  fileNames$te70Lib <- gsub(pattern = "standby_sequences.fa", replacement = "standby_707070.fa", x = fileNames$teStandbyLib)
  fileNames$te70FilterLog <- gsub(fileNames$te70Lib, pattern = "standby_707070.fa", replacement = "707070_filter.log")
  fileNames$teStandBlastLog <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = "blast707070.log")
  
  fileNames$teIncompleteNewfam <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH/incomplete_newfam.fa")
  
  
  
  fileNames$te70FiltLib <- gsub(pattern = "standby_707070.fa", replacement = "standby_707070_filtered.fa",fileNames$te70Lib)
  
  
  fileNames$teFinalRenamed <- paste0(fileNames$teOutDir, "/", species, "_", strain, "_curated-TE-library.fa")
  fileNames
}
