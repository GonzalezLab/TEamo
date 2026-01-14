
run_MCH_MI <- function(libPath, genome, outDir, cores, logFile, dbFile) {
  if (file.exists(logFile)) {
    warning("MCHelper MI already executed, skipping")
    return(invisible(FALSE))
  }
  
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
      , "-v", "Y"
    )
    , stdout = logFile
    , stderr = logFile
    , wait = FALSE #FALSE avoidS frozen app while running MCHelper (send process to background)
  )
  message("MI module sent to background...\n")
}
