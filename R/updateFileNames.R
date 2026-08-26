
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
#'   curation, kept models, final library, and annotation modules.
#'
#' @details
#' Key path groups populated:
#' \itemize{
#'   \item \code{teBase}, \code{teGenome}, \code{teRepeatLib} — base paths
#'   \item \code{rm2Dir}, \code{helOutDir} — TE modelling
#'   \item \code{teOutDir}, \code{teCleanLib}, \code{teAutoDir}, … — automatic
#'     curation
#'   \item \code{teKeptDir}, \code{teKeptModelsLib}, \code{teNon80Lib}, … —
#'     kept-models family assignment steps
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
  fileNames$hiteDir <- file.path(fileNames$rm2Dir, "HiTE")
  
  
  ## Base folder ----
  fileNames$teOutDir <- file.path(fileNames$teBase, "MCH_output") #./data/species/strain/MCH_output
  fileNames$teCleanLib <- file.path(fileNames$teOutDir, paste0(strain, "-clean_families.fa")) #./data/species/strain/MCH_output/strain-clean_families.fa
  fileNames$teAutoMchLog <- file.path(fileNames$teOutDir, "mchelper_automatic.log") #./data/species/strain/MCH_output/mchelper_automatic.log
  
  ## Automatic Curation folder ----
  fileNames$teAutoDir <- file.path(fileNames$teOutDir, "AutoCurated") #./data/MCH_output/species/strain/AutoCurated
  fileNames$teAutoMiLog <- file.path(fileNames$teAutoDir, "mchelper_manual.log") #./data/MCH_output/species/strain/AutoCurated/mchelper_manual.log
  fileNames$teAutoCuratedLib <- file.path(fileNames$teAutoDir, "curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/curated_sequences_NR.fa
  fileNames$teAutoCuratedTmpLib <- file.path(fileNames$teAutoDir, "tmp_curated_sequences_NR.fa") #./data/MCH_output/species/strain/AutoCurated/tmp_curated_sequences_NR.fa
  
  ## Automatic MI folder ---- # This is the folder for MI module
  fileNames$teAutoMiDir <- file.path(fileNames$teAutoDir,"MI_MCH") #./data/MCH_output/species/strain/AutoCurated/MI_MCH
  fileNames$teManualTrimDir <- file.path(fileNames$teAutoMiDir, "trimming")
  fileNames$teAutoMsaDir <- file.path(fileNames$teAutoMiDir, "MSA_extended")
  
  ## Complete-incomplete folder ----
  fileNames$teCompIncompDir <- file.path(fileNames$teOutDir, "CompleteIncomplete")
  fileNames$teComIncompLog <- file.path(fileNames$teOutDir, "complete-incomplete.log")
  fileNames$teCompleteLib <- file.path(fileNames$teCompIncompDir, "curated_sequences_NR.complete.fa")
  fileNames$teIncompleteLib <- file.path(fileNames$teCompIncompDir, "curated_sequences_NR.incomplete.fa")
  
  ## Complete models folder ----
  fileNames$teCompleteDir <- file.path(fileNames$teCompIncompDir, "CompleteModels")
  fileNames$teCompleteTmpLib <- file.path(fileNames$teCompleteDir, "tmp_curated_sequences_NR.complete.fa")
  fileNames$teCompleteMiLog <- file.path(fileNames$teCompleteDir, "mchelper_manual.log")
  fileNames$teCompleteMiDir <- file.path(fileNames$teCompleteDir, "MI_MCH")
  fileNames$teCompleteMsaDir <- file.path(fileNames$teCompleteMiDir, "MSA_extended")
  
  
  ## Complete kept models folder ----
  fileNames$teCompleteKeptDir <- file.path(fileNames$teCompleteDir, "KeptModels")
  fileNames$teCompleteKeptLib <- file.path(fileNames$teCompleteKeptDir, "complete_kept_models.fa")
  fileNames$teComplete80Blast <- file.path(fileNames$teCompleteKeptDir, "complete_kept_models_vs_allDBs.blast")
  fileNames$teComplete80BlastLog <- file.path(fileNames$teCompleteKeptDir, "blast808080.log")
  fileNames$teComplete80AssignLog <- file.path(fileNames$teCompleteKeptDir, "assign_families.log")
  fileNames$teCompleteNon80Lib <- file.path(fileNames$teCompleteKeptDir, "complete_kept_non808080.fa")
  fileNames$teCompleteNon80TmpLib <- file.path(fileNames$teCompleteKeptDir, "tmp_complete_kept_non808080.fa")
  fileNames$teCompleteNon80OutDir <- file.path(fileNames$teCompleteKeptDir, "MI_MCH")
  fileNames$teCompleteNon80MchLog <- file.path(fileNames$teCompleteKeptDir, "mchelper_manual.log")
  fileNames$teCompleteNon80RecovLib <- file.path(fileNames$teCompleteKeptDir, "complete_kept_808080_recovered.fa")
  fileNames$teComplete80Lib <- file.path(fileNames$teCompleteKeptDir, "complete_kept_808080.fa")
  
  fileNames$teMchTmpDb <- file.path(fileNames$teCompleteKeptDir, "allDatabases.clustered_rename_extended.fa")
  
  ## Incomplete models folder ----
  fileNames$teIncompleteDir <- file.path(fileNames$teCompIncompDir, "IncompleteModels")
  fileNames$teIncompleteKeptLib <- file.path(fileNames$teIncompleteDir, "incomplete_models.fa")
  fileNames$teIncomplete80Blast <- file.path(fileNames$teIncompleteDir, "incomplete_models_vs_allDBs.blast")
  fileNames$teIncomplete80BlastLog <- file.path(fileNames$teIncompleteDir, "blast808080.log")
  fileNames$teIncomplete80AssignLog <- file.path(fileNames$teIncompleteDir, "assign_families.log")
  fileNames$teIncompleteNon80Lib <- file.path(fileNames$teIncompleteDir, "incomplete_non808080.fa")
  fileNames$teIncompleteNon80OutDir <- file.path(fileNames$teIncompleteDir, "MI_MCH")
  fileNames$teIncompleteNon80MchLog <- file.path(fileNames$teIncompleteDir, "mchelper_manual.log")
  fileNames$teIncompleteNon80TmpLib <- file.path(fileNames$teIncompleteDir, "tmp_incomplete_non808080.fa")
  fileNames$teIncompleteNon80RecovLib <- file.path(fileNames$teIncompleteDir, "incomplete_808080_recovered.fa")
  fileNames$teIncomplete80Lib <- file.path(fileNames$teIncompleteDir, "incomplete_808080.fa")
  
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
  
  fileNames$teManualDiscardedLib <- file.path(fileNames$teAutoMiDir, "discarded_sequences.fa")
  
  fileNames$teFinalRenamed <- file.path(fileNames$teOutDir, paste0(species, "_", strain, "_curated-TE-library.fa"))
  fileNames$teFinalLib <- fileNames$teFinalRenamed  # Alias for annotation module
  
  fileNames
}
