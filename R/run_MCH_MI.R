
#' Run MCHelper TE-Aid manual inspection (MI) module in the background
#'
#' Launches MCHelper in \code{-r T} (TE-Aid only) mode for a given TE library,
#' then calls \code{extend_consensus()} via Rscript to generate the extended
#' MSA alignments used in the Manual Inspection module. Both steps run
#' asynchronously (background process) so the Shiny app remains responsive.
#' Skips execution if the log file already exists (idempotent).
#'
#' @param libPath Character string. Path to the input FASTA TE library.
#' @param genome Character string. Path to the genome assembly FASTA.
#' @param outDir Character string. Output directory for the MCHelper MI run.
#' @param cores Integer. Number of CPU cores.
#' @param logFile Character string. Path for the MCHelper MI log file.
#' @param dbFile Character string. Path to the BLAST reference database used
#'   by MCHelper.
#'
#' @return Called for its side effects (launches background process).
#'   Invisibly \code{FALSE} if the log already exists.
#'
#' @seealso \code{\link{run_808080_pipeline}}, \code{\link{run_MCH_automatic}}
run_MCH_MI <- function(libPath, genome, outDir, cores, logFile, dbFile, non80Lib, tmpLib) {
  if (file.exists(logFile)) {
    warning("MCHelper MI already executed, skipping")
    return(invisible(FALSE))
  }
  
  if (!file.exists(libPath)) {
    warning("Missing non 808080 library, skipping")
    write(
      file = logFile
      , x = paste("The library", libPath, "does not exist, skipping MCH MI execution")
    )
    file.create(tmpLib) # create a dummy temporal lib to move pipeline forward
    return(invisible(FALSE))
  }
  
  extDir <- file.path(outDir, "MSA_extended")
  extLog <- file.path(outDir, "flank_extend.log")
  system2(
    "conda"
    , args = c(
      "run -n TEamo --no-capture-output",
      "python3",
      "MCHelper/MCHelper.py"
      ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
      , "--input_type", "fasta",
      "-l", libPath
      , "-g", genome
      , "-o", outDir
      , "-t", cores
      , "--db_file", dbFile
      , "-v", "Y", ">", logFile
      # Create the temporary non 8080 file
      , "&&", "cp", non80Lib, tmpLib
      # Call extend consensus
      , "&&", "Rscript", "-e"
      , shQuote(paste0(
        "source('R/extend_consensus.R');extend_consensus("
        , "genome='", genome, "',"
        , "fasta_in='", libPath, "',"
        , "outdir='", extDir, "',"
        , "cores=", cores, ","
        , "logFile='", logFile, "'"
        , ")"
      ))
    )
    , stdout = extLog
    , stderr = extLog
    , wait = FALSE #FALSE avoidS frozen app while running MCHelper (send process to background)
  )
  message("MI module sent to background...\n")
}
