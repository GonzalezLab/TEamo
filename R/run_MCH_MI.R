
run_MCH_MI <- function(libPath, genome, outDir, cores, logFile, dbFile) {
  if (file.exists(logFile)) {
    warning("MCHelper MI already executed, skipping")
    return(invisible(FALSE))
  }
  extDir <- file.path(outDir, "MSA_extended")
  extLog <- file.path(outDir, "flank_extend.log")
  system2(
    "conda"
    , args = c(
      "run -n TEammo --no-capture-output",
      "python3",
      "mchelper-ats/MCHelper.py"
      ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
      , "--input_type", "fasta",
      "-l", libPath
      , "-g", genome
      , "-o", outDir
      , "-t", cores
      , "--db_file", dbFile
      , "-v", "Y", ">", logFile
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
