
run_MCH_automatic <- function(fileNames, cores, buscoLib, mchDb, eParam, xParam, sParam) {
  if (file.exists(fileNames$teAutoCuratedLib)) {
    warning("Automatic curation already executed, skipping")
    return(invisible(FALSE))
  }
  if (file.exists(fileNames$teAutoMchLog)) {
    warning("Automatic curation log exist, skipping")
    return(invisible(FALSE))
  }
  extLog <- file.path(dirname(fileNames$teAutoMiLog), "flank_extend.log")
  system2(
    "conda",
    args = c(
      "run -n TEammo --no-capture-output",
      "python3",
      "mchelper-ats/MCHelper.py",
      "-r", "A",
      "-a", "F",
      "--input_type", "fasta",
      "-l", fileNames$teCleanLib,
      "-g", fileNames$teGenome
      ,"-o", fileNames$teAutoDir,
      "-c", "1",
      "-t", cores,
      "-b", buscoLib
      , "--db_file", mchDb
      , "-s", sParam
      , "-x", xParam
      , "-e", eParam
      , "-v", "Y >", fileNames$teAutoMchLog #verbose output to be able to monitor the script
      , "&& cp", fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib
      , "&& conda run -n TEammo --no-capture-output python3",
      "mchelper-ats/MCHelper.py"
      ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
      , "--input_type", "fasta",
      "-l", fileNames$teAutoCuratedLib,
      "-g", fileNames$teGenome
      , "-o", fileNames$teAutoMiDir,
      "-t", cores
      , "--db_file", mchDb
      , "-v", "Y > ", fileNames$teAutoMiLog
      # Call extend_consensus via Rscript
      , "&& Rscript -e"
      , shQuote(paste0(
        "source('R/extend_consensus.R');extend_consensus("
        , "genome='", fileNames$teGenome, "',"
        , "fasta_in='", fileNames$teAutoCuratedTmpLib, "',"
        , "outdir='", fileNames$teAutoMsaDir, "',"
        , "cores=", cores, ","
        , "logFile='", fileNames$teAutoMiLog, "'"
        , ")"
      ))
    )
    , stdout = extLog
    , stderr = extLog
    , wait = FALSE
  )## esto genera el archivo curated_sequences_NR.fa que usaremos para revisar manualmente
  dir.create(fileNames$teCompleteDir)
  dir.create(fileNames$teIncompleteOutDir)
  dir.create(fileNames$teStandbyDir)
}
