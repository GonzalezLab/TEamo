
#' Restart the standby-models curation step
#'
#' Removes all files generated during the standby pipeline (BLAST output,
#' logs, extended database, and filtered 70-70-70 library), then cascades the
#' restart to the incomplete-models step.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether modal dialogs are used (passed through).
#' @param mchStatus Reactive value holding the current pipeline status.
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{restart_incomplete_models}}
restart_standby_models <- function(fileNames, teLibs, modal, mchStatus) {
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
  
  restart_incomplete_models(fileNames, teLibs, modal, mchStatus)
  message("Standby models restarted")
  TRUE
}

#' Run the standby-models recovery pipeline
#'
#' Orchestrates the three-step standby recovery: (1) grows the reference
#' database by adding all high-confidence models, (2) runs a permissive
#' BLASTn (70-70-70) against the extended database, and (3) filters the
#' recovered sequences with \code{cross_match} via the Curation Toolkit.
#' If no standby sequences exist, writes a dummy log and skips BLAST/filter.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param nCores Integer. Number of CPU cores for BLASTn.
#' @param modal Logical. Whether to show modal spinners. Default is
#'   \code{FALSE}.
#' @param dbFile Character string. Path to the reference BLAST database
#'   (used as the base for database extension).
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{grow_database}}, \code{\link{run_blast_707070}},
#'   \code{\link{filter_70}}
run_standby_pipeline <- function(
    fileNames,
    nCores
    , modal = FALSE
    , dbFile
) {
  
  message("=== Running standby pipeline ===")
  
  ## 1 Grow database
  
  grow_database(
    libFile = fileNames$te80RecovLib
    , dbFile = dbFile
    , newDbFile = fileNames$te70InputDb
    , modal = modal
  )
  if (!file.exists(fileNames$teStandbyLib)) {
    if(modal) {
      showModal(modalDialog(
        title = "There are no standby sequences!"
        , tags$p("Database has been extended with high confidence models and you can now review the Incomplete models")
        , footer = modalButton("Close")
        , easyClose = TRUE
      ))
    }
    # Create a "fake" log to force pipeline continuity
    writeLines("There are no standby sequences, skipping!", con = fileNames$teStandBlastLog)
    return(invisible(TRUE))
  }
  
  run_blast_707070(
    query = fileNames$teStandbyLib
    , dbFile = fileNames$te70InputDb
    , cores = nCores
    , blastFile = fileNames$teStandBlast
    , blastLog = fileNames$teStandBlastLog
    , recovLib = fileNames$te70Lib
    , modal = modal
  )
  
  filter_70(
    recovFile = fileNames$te70Lib
    , filteredLib = fileNames$te70FiltLib
    , filterLog = fileNames$te70FilterLog
    , modal = modal
  )
  
  message("=== Standby pipeline completed ===")
  
  invisible(TRUE)
}

#' Extend the BLAST reference database with high-confidence TE models
#'
#' Concatenates the high-confidence recovered library with the reference
#' database to create a temporary extended database, then rebuilds the BLAST
#' index. Skips execution if the extended database already exists (idempotent).
#'
#' @param libFile Character string. Path to the high-confidence TE library
#'   (e.g. \code{complete_808080_recovered.fa}).
#' @param dbFile Character string. Path to the current reference database.
#' @param newDbFile Character string. Path for the extended database.
#' @param modal Logical. Whether to show a modal spinner. Default is
#'   \code{FALSE}.
#'
#' @return \code{TRUE} invisibly on success.
grow_database <- function(libFile, dbFile, newDbFile, modal = FALSE) {
  if(file.exists(newDbFile)) {
    warning("Database has been grown, skipping")
    return(invisible(TRUE))
  }
  
  message("Growing BLAST database")
  if(modal) {
    modalSpinner(
      title = "Adding high confidence model to database"
      , text = "Creating and indexing the extended database"
      , close = FALSE
    )
  }
  # 1. Grow database
  system(paste("cat", libFile, dbFile, ">", newDbFile))
  
  # 2. Indexar base de datos
  system2(
    "conda"
    , args = c(
      "run -n TEammo makeblastdb -in"
      , newDbFile
      , "-dbtype nucl"
    )
  )
  if(modal) removeModal()
  invisible(TRUE)
}

#' Run BLASTn with 70% identity and 70% coverage thresholds for standby recovery
#'
#' Aligns standby sequences against the extended database with a more permissive
#' 70-70 rule, writes the recovered sequences to a FASTA file, and logs the
#' results. Skips execution if the log file already exists (idempotent).
#'
#' @param query Character string. Path to the standby library FASTA.
#' @param dbFile Character string. Path to the extended reference database.
#' @param blastFile Character string. Path for the BLAST output (format 6).
#' @param blastLog Character string. Path for the BLAST log.
#' @param cores Integer. Number of CPU threads.
#' @param recovLib Character string. Path for the recovered sequences FASTA.
#' @param modal Logical. Whether to show a modal spinner. Default is
#'   \code{FALSE}.
#'
#' @return \code{FALSE} invisibly if already done; \code{TRUE} invisibly on
#'   success.
#'
#' @seealso \code{\link{filter_70}}
run_blast_707070 <- function(
    query,
    dbFile,
    blastFile,
    blastLog,
    cores
    , recovLib
    , modal = FALSE
) {
  if (file.exists(blastLog)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
  
  message("Running BLAST 70-70-70")
  if(modal) {
    modalSpinner(
      title = "Running blastn on StandBy models"
      , text = "Running blast with 707070 rule"
      , close = FALSE
    )
  }
  
  system2(
    "conda",
    args = c(
      "run -n TEammo --no-capture-output"
      , "blastn"
      ,"-query", query
      ,"-db", dbFile
      , "-num_threads", cores
      , "-outfmt 6 -qcov_hsp_perc 70 -perc_identity 70 -max_hsps 1"
      , "-out", blastFile
    )
    , stdout = blastLog
    , stderr = blastLog
    , wait = TRUE
  )
  
  # Write 707070 library
  
  hits70 <- read.table(
    blastFile, sep = "\t", comment.char = ""
    , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")
  )$qseqid %>% unique()
  
  teLib <- Biostrings::readDNAStringSet(query)
  
  teLib[hits70] %>%
    Biostrings::writeXStringSet(filepath = recovLib)
  
  if(modal) removeModal()
  invisible(TRUE)
}



#' Filter 70-70-70 BLAST hits using cross_match via the Curation Toolkit
#'
#' Runs the \code{707070_filtering} module of \code{curation_toolkit.py},
#' which uses \code{cross_match} to validate that each recovered standby
#' sequence shows significant alignments (score > 300) exclusively to TEs
#' of the same order or superfamily. Skips execution if the log file already
#' exists (idempotent).
#'
#' @param recovFile Character string. Path to the 70-70-70 recovered FASTA.
#' @param filteredLib Character string. Path for the filtered output FASTA.
#' @param filterLog Character string. Path for the log file.
#' @param modal Logical. Whether to show a modal spinner. Default is
#'   \code{FALSE}.
#'
#' @return Called for its side effects. Invisibly \code{NULL}.
filter_70 <- function(
    recovFile
    , filteredLib
    , filterLog
    , modal = FALSE
) {
  
  if (file.exists(filterLog)) {
    warning("Filtering already executed, skipping")
    return(invisible(FALSE))
  }
  
  if(modal) {
    modalSpinner(
      title = "Running filtering on 707070 models"
      , text = "Running cross match with Curation module"
      , close = FALSE
    )
  }
  
  system2(
    "conda"
    , args = c(
      "run -n TEammo python3"
      , "Curation_toolkit/curation_toolkit.py 707070_filtering"
      , recovFile #input lib path
      , filteredLib #output lib path
    )
    , stdout = filterLog
    , stderr = filterLog
    , wait = TRUE
  )
  if(modal) removeModal()
}

