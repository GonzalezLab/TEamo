
run_MCH_automatic <- function(libPath, genome, outDir, cores, logFile, buscoLib) {
  if (file.exists(logFile)) {
    warning("Automatic curation already executed, skipping")
    return(invisible(FALSE))
  }
  
  system2(
    "conda",
    args = c(
      "run",
      "-n", "MCHelper",
      "--no-capture-output",
      "python3",
      "mchelper-ats/MCHelper.py",
      "-r", "A",
      "-a", "F",
      "--input_type", "fasta",
      "-l", libPath,
      "-g", genome 
      ,"-o", outDir,
      "-c", "1",
      "-t", cores,
      "-b", buscoLib
      , "-v", "Y" #verbose output to be able to monitor the script
    )
    , stdout = logFile
    , stderr = logFile
    # , wait = FALSE
  )## esto genera el archivo curated_sequences_NR.fa que usaremos para revisar manualmente
}
