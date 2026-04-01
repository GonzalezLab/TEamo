
#' Run the 80-80-80 homology-based family assignment pipeline
#'
#' Executes the three-step pipeline used for both complete and incomplete
#' TE models: (1) BLASTn against the reference database with 80% identity and
#' 80% coverage, (2) automated family assignment using the 80-80-80 rule, and
#' (3) MCHelper TE-Aid manual inspection of the non-808080 sequences.
#'
#' @param teLib Character string. Path to the input FASTA TE library.
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param cores Integer. Number of CPU cores for BLASTn and MCHelper.
#' @param dbFile Character string. Path to the BLAST reference database.
#' @param blastFile Character string. Path for the BLASTn output file.
#' @param blastLog Character string. Path for the BLASTn log.
#' @param assignLog Character string. Path for the family-assignment log.
#' @param non80Lib Character string. Path for the FASTA of non-808080 sequences.
#' @param miDir Character string. Output directory for the MCHelper MI run.
#' @param mchLog Character string. Path for the MCHelper MI log.
#' @param tmpLib Character string. Path for the temporary non-808080 library
#'   (copied from \code{non80Lib} after MCHelper starts).
#' @param modal Logical. Whether to show modal spinners. Default is
#'   \code{FALSE}.
#'
#' @return \code{TRUE} invisibly on success.
#'
#' @seealso \code{\link{run_808080_blast}}, \code{\link{run_assign_families}},
#'   \code{\link{run_MCH_MI}}
run_808080_pipeline <- function(teLib, fileNames, teLibs, cores, dbFile, blastFile, blastLog, assignLog, non80Lib, miDir, mchLog, tmpLib, modal = FALSE) {
  
  message("Running completeModels pipeline")
  
  ## 1. Blast
  run_808080_blast(
    query   = teLib,
    db      = dbFile,
    cores   = cores,
    logFile = blastLog
    , blastFile = blastFile
    , modal = modal
  )
  
  strain <- teLib %>% strsplit(split = "/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
  
  ## 2. Assign families
  run_assign_families(
    strain  = strain,
    libPath     = teLib,
    blastFile   = blastFile,
    logFile = assignLog
    , modal = modal
  )
  
  ## 3. MCHelper
  if(modal){
    # Prevent showing modal when MI has already finished
    if(file.exists(mchLog)) {
      message("Log file exists")
      if(tail(readLines(mchLog), 1) == "MCHelper with TE-Aid successfully run"){
        message("MI has finished")
        return(invisible(TRUE))
      }
    }
  }
  run_MCH_MI(
    libPath = non80Lib
    , genome = fileNames$teGenome
    , outDir = miDir
    , cores = cores
    , logFile = mchLog
    , dbFile = dbFile
  )
  # Create a dummy temporal file when there is non80 lib
  file.create(tmpLib)
  file.copy(non80Lib, tmpLib, overwrite = TRUE)
  ## 4. Reload libs
  loadLibs(fileNames, teLibs)
  
  invisible(TRUE)
}

#' Run BLASTn with 80% identity and 80% coverage thresholds
#'
#' Aligns a TE library against a reference database using the 80-80 rule.
#' Skips execution if the log file already exists (idempotent).
#'
#' @param query Character string. Path to the query FASTA library.
#' @param db Character string. Path to the BLAST reference database.
#' @param cores Integer. Number of CPU threads.
#' @param logFile Character string. Path for the log file.
#' @param blastFile Character string. Path for the BLAST output (format 6).
#' @param modal Logical. Whether to show a modal spinner.
#'
#' @return \code{FALSE} invisibly if already done; \code{TRUE} invisibly on
#'   success.
run_808080_blast <- function(query, db, cores, logFile, blastFile, modal) {
  if (file.exists(logFile)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
  
  if (!file.exists(query)) {
    warning("Missing non 808080 library, skipping")
    write(
      file = logFile
      , x = paste("The library", query, "does not exist, skipping BLAST execution")
    )
    return(invisible(FALSE))
  }
  
  if(modal){
    modalSpinner(
      title = paste("Running Blast 80 80 80 for ", query)
      , text = "Please wait"
      , close = FALSE
    )
  }
  system2(
    "conda",
    args = c(
      "run -n TEammo --no-capture-output",
      "blastn",
      "-query", query,
      "-db", db,
      "-num_threads", cores,
      "-outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1"
      , "-out", blastFile
    ),
    stdout = logFile,
    stderr = logFile,
    wait = TRUE
  )
  if(modal) removeModal()
  invisible(TRUE)
}

#' Assign TE families using the 80-80-80 rule via the Curation Toolkit
#'
#' Calls the \code{assign_families} module of \code{curation_toolkit.py} to
#' classify sequences into known families based on the BLAST results, and to
#' separate them into 808080 and non-808080 output files. Skips execution if
#' the log file already exists (idempotent).
#'
#' @param strain Character string. Strain name (used as prefix in output IDs).
#' @param libPath Character string. Path to the input TE library FASTA.
#' @param blastFile Character string. Path to the BLAST output (format 6).
#' @param logFile Character string. Path for the log file.
#' @param modal Logical. Whether to show a modal spinner.
#'
#' @return \code{FALSE} invisibly if already done; \code{TRUE} invisibly on
#'   success.
run_assign_families <- function(strain, libPath, blastFile, logFile, modal) {
  if (file.exists(logFile)) {
    warning("Families already assign, skipping")
    return(invisible(FALSE))
  }
  
  if (!file.exists(libPath)) {
    warning("Missing non 808080 library, skipping")
    write(
      file = logFile
      , x = paste("The library", libPath, "does not exist, skipping assign families execution")
    )
    return(invisible(FALSE))
  }
  
  if(modal){
    modalSpinner(
      title = paste("Assigning families to", libPath)
      , text = "Please wait"
      , close = FALSE
    )
  }
  system2(
    "conda"
    , args = c(
      "run"
      , "-n", "TEammo"
      , "--no-capture-output"
      , "python3"
      , "Curation_toolkit/curation_toolkit.py"
      , "assign_families" #curation toolkit module
      , strain #strainID
      , libPath #complete TE library
      , blastFile #blast result
      , gsub(libPath, pattern = "_models.fa", replacement = "") # output files prefix
    )
    , stdout = logFile
    , stderr = logFile
    , wait = TRUE
  )
  if(modal) removeModal()
  invisible(TRUE)
}

