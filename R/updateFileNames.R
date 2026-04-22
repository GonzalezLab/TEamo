
#' Build the full set of file paths for a selected species/strain
#'
#' Populates a \code{fileNames} list with all paths needed by the curation
#' pipeline for the species/strain combination identified by
#' \code{selectedRow} in the master table. All paths follow the TEamo
#' directory convention:
#' \code{./data/<species>/<strain>/<module>/<file>}.
#'
#' @param fileNames A list (typically created with \code{reactiveValues()}) to
#'   be populated with file path entries.
#' @param teData Data frame. The master table of available assemblies, with at
#'   least \code{Species}, \code{Strain}, \code{Genome_file}, and
#'   \code{Raw_file} columns.
#' @param selectedRow Integer. 1-based index of the selected row in
#'   \code{teData}.
#'
#' @return The updated \code{fileNames} list with entries for all pipeline
#'   input/output files covering: raw libraries, RM2 output, MCHelper automatic
#'   curation, complete models, standby models, incomplete models, final
#'   library, and annotation modules.
#'
#' @details
#' Key path groups populated:
#' \itemize{
#'   \item \code{teBase}, \code{teGenome}, \code{teRepeatLib} — base paths
#'   \item \code{rm2Dir}, \code{helOutDir} — TE modelling
#'   \item \code{teOutDir}, \code{teCleanLib}, \code{teAutoDir}, … — automatic
#'     curation
#'   \item \code{teCompleteDir}, \code{teStandbyDir}, \code{teIncompleteOutDir}
#'     — family assignment steps
#'   \item \code{teFinalMchDir}, \code{teFinalRenamed} — final library
#'   \item \code{teAnnotationDir}, \code{octftaDir} — genome annotation
#' }
#'
#' @seealso \code{\link{getMchStatus}}, \code{\link{loadLibs}}
#'
#' @examples
#' \dontrun{
#' fileNames <- reactiveValues()
#' fileNames <- updateFileNames(fileNames, masterTable, selectedRow = 2)
#' }
updateFileNames <- function(fileNames, teData, selectedRow) {
  
  species <- teData[selectedRow, "Species"]
  strain <- teData[selectedRow, "Strain"]
  
  fileNames$teBase <- file.path("./data", species, strain)
  
  fileNames$teGenome <- teData[selectedRow, "Genome_file"]
  fileNames$teRepeatLib <- teData[selectedRow, "Raw_file"]
  
  # Store the original genome filename for display purposes
  if ("Genome" %in% colnames(teData)) {
    fileNames$teGenomeDisplayName <- teData[selectedRow, "Genome"]
  } else {
    fileNames$teGenomeDisplayName <- basename(fileNames$teGenome)
  }
  
  ## TE Modeling folder ----
  fileNames$rm2Dir <- file.path(fileNames$teBase, "RM2_output")
  fileNames$helOutDir <- file.path(fileNames$rm2Dir, "heliano")
  
  
  ## Base folder ----
  fileNames$teOutDir <- file.path(fileNames$teBase, "MCH_output") #./data/MCH_output/species/strain
  fileNames$teCleanLib <- file.path(fileNames$teOutDir, paste0(strain, "-clean_families.fa")) #./data/MCH_output/species/strain/strain-clean_families.fa
  fileNames$teAutoMchLog <- file.path(fileNames$teOutDir, "mchelper_automatic.log") #./data/MCH_output/species/strain/mchelper_automatic.log
  
  ## Automatic Curation folder ----
  fileNames$teAutoDir <- file.path(fileNames$teOutDir, "AutoCurated") #./data/MCH_output/species/strain/AutoCurated
  fileNames$teAutoMiLog <- file.path(fileNames$teAutoDir, "mchelper_manual.log") #./data/MCH_output/species/strain/AutoCurated/mchelper_manual.log
  fileNames$teAutoCuratedLib <- file.path(fileNames$teAutoDir, "curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/curated_sequences_NR.fa
  fileNames$teAutoCuratedTmpLib <- file.path(fileNames$teAutoDir, "tmp_curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/tmp_curated_sequences_NR.fa
  
  ## Automatic MI folder ---- # This is the folder for MI module
  fileNames$teAutoMiDir <- file.path(fileNames$teAutoDir,"MI_MCH") #./data/MCH_output/species/strain/AutoCurated/MI_MCH
  fileNames$teManualTrimDir <- file.path(fileNames$teAutoMiDir, "trimming")
  fileNames$teAutoMsaDir <- file.path(fileNames$teAutoMiDir, "MSA_extended")
  
  ## Kept Models folder ----
  fileNames$teKeptDir <- file.path(fileNames$teOutDir, "KeptModels")
  fileNames$teModelsKept <- file.path(fileNames$teKeptDir, "curated_kept_models.fa")
  
  ## Complete Models folder ----
  fileNames$teCompleteDir <- file.path(fileNames$teOutDir, "CompleteModels")
  fileNames$teCompleteModelsLib <- file.path(fileNames$teCompleteDir, "complete_models.fa")
  fileNames$te80OutDir <- file.path(fileNames$teCompleteDir, "MI_MCH")
  fileNames$te80TrimDir <- file.path(fileNames$te80OutDir, "trimming")
  fileNames$te80RecovLib <- file.path(fileNames$teCompleteDir, "complete_808080_recovered.fa")
  fileNames$teNon80Lib <- file.path(fileNames$teCompleteDir, "complete_non808080.fa")
  fileNames$teNon80TmpLib <- file.path(fileNames$teCompleteDir, "tmp_complete_non808080.fa")
  fileNames$te80Lib <- file.path(fileNames$teCompleteDir, "complete_808080.fa")
  
  ## StandBy Models folder ----
  fileNames$teStandbyDir <- file.path(fileNames$teOutDir, "StandByModels")
  fileNames$teStandbyLib <- file.path(fileNames$teStandbyDir, "standby_sequences.fa")
  fileNames$teStandBlastLog <- file.path(fileNames$teStandbyDir, "standby_blast707070.log")
  fileNames$teStandBlast <- file.path(fileNames$teStandbyDir, "standby_vs_allDBs.blast")
  
  
  ## Incomplete Models folder ----
  fileNames$teIncompleteOutDir <- file.path(fileNames$teOutDir, "IncompleteModels")
  fileNames$teIncompleteModelsLib <- file.path(fileNames$teIncompleteOutDir, "incomplete_models.fa")
  fileNames$teIncompleteNon80Tmp <- file.path(fileNames$teIncompleteOutDir, "tmp_incomplete_non808080.fa")
  fileNames$teIncompleteAssignLog <- file.path(fileNames$teIncompleteOutDir, "assign_families_incomplete.log")
  fileNames$teIncompleteMiDir <- file.path(fileNames$teIncompleteOutDir, "MI_MCH")
  fileNames$teIncompleteNon80Log <- file.path(fileNames$teIncompleteOutDir, "mchelper_manual_incomplete.log")
  fileNames$teIncompleteRecovLib <- file.path(fileNames$teIncompleteOutDir, "incomplete_808080_recovered.fa")
  fileNames$teIncompleteNon80 <- file.path(fileNames$teIncompleteOutDir, "incomplete_non808080.fa")
  fileNames$teIncompleteBlast <- file.path(fileNames$teIncompleteOutDir, "incomplete_models_vs_allDBs.blast")
  fileNames$teIncompleteBlastLog <- file.path(fileNames$teIncompleteOutDir, "blast808080_incomplete.log")
  fileNames$teIncompleteTrimDir <- file.path(fileNames$teIncompleteMiDir, "trimming")
  fileNames$teIncomplete80 <- file.path(fileNames$teIncompleteOutDir, "incomplete_808080.fa")
  
  ## Final library folder ----
  fileNames$teFinalMchDir <- file.path(fileNames$teOutDir, "FinalLib")
  fileNames$teFinalNR <- file.path(fileNames$teFinalMchDir, "final_curated_NR.fa")
  fileNames$teFinalJoinLog <- file.path(x = fileNames$teFinalMchDir, "join_libraries.log")
  fileNames$teFinalJoin <- file.path(x = fileNames$teFinalMchDir, "final_curated_R_tmp.fa")
  fileNames$teFinalJoinRename <- file.path(fileNames$teFinalMchDir, "final_curated_R.fa")
  fileNames$teFinalRenameLog <- file.path(fileNames$teFinalMchDir, "rename_libraries.log")
  fileNames$teFinalCdhitLog <- file.path(fileNames$teFinalMchDir, "cd-hit_final.log")
  fileNames$teFinalMchLog <- file.path(fileNames$teFinalMchDir, "mchelper_manual_final.log")
  fileNames$teFinalMiDir <- file.path(fileNames$teFinalMchDir, "MI_MCH")
  
  fileNames$teFinishLog <- file.path(fileNames$teFinalMchDir, "finish_curation.log")
  
  ## Annotation folder ----
  fileNames$teAnnotationDir <- file.path(fileNames$teBase, "Annotation")
  fileNames$teRmDir <- file.path(fileNames$teAnnotationDir, "RM")
  fileNames$teRmLog <- file.path(fileNames$teRmDir, "repeatmasker.log")
  
  ## OCTFTA (OneCodeToFindThemAll) folder ----
  fileNames$octftaDir <- file.path(fileNames$teAnnotationDir, "OCTFTA")
  fileNames$octftaBuildLog <- file.path(fileNames$octftaDir, "build_dictionary.log")
  fileNames$octftaClean <- file.path(fileNames$octftaDir, "RM-clean.out")
  fileNames$octftaDict <- file.path(fileNames$octftaDir, "octfta_dict.txt")
  fileNames$octftaLog <- file.path(fileNames$octftaDir, "octfta.log")
  
  fileNames$te80Blast <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_models_vs_allDBs.blast")
  # fileNames$teManualSplittedLib <- file.path(fileNames$teAutoMiDir, "splitted_curated_sequences_NR.fa")
  fileNames$teManualDiscardedLib <- file.path(fileNames$teAutoMiDir, "discarded_sequences.fa")
  
  
  
  
  fileNames$te80BlastLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "blast808080.log")
  fileNames$te80AssignLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "assign_families.log")
  fileNames$te80MchLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "mchelper_manual.log")
  
  fileNames$te70InputDb <- gsub(pattern = "standby_sequences.fa", replacement = "allDatabases.clustered_merged.fa", x = fileNames$teStandbyLib)
  fileNames$te70Lib <- gsub(pattern = "standby_sequences.fa", replacement = "standby_707070.fa", x = fileNames$teStandbyLib)
  fileNames$te70FilterLog <- gsub(fileNames$te70Lib, pattern = "standby_707070.fa", replacement = "707070_filter.log")
  fileNames$teStandBlastLog <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = "blast707070.log")
  
  fileNames$teIncompleteNewfam <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH/incomplete_newfam.fa")
  
  
  
  fileNames$te70FiltLib <- gsub(pattern = "standby_707070.fa", replacement = "standby_707070_filtered.fa",fileNames$te70Lib)
  
  
  fileNames$teFinalRenamed <- file.path(fileNames$teOutDir, paste0(species, "_", strain, "_curated-TE-library.fa"))
  fileNames$teFinalLib <- fileNames$teFinalRenamed  # Alias for annotation module
  
  fileNames
}
