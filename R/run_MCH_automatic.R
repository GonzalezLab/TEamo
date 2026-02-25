
#' Run MCHelper in fully automatic curation mode
#'
#' Executes MCHelper with \code{-r A -a F} to perform automated curation of
#' the clean TE library, followed by a second MCHelper run in TE-Aid mode
#' (\code{-r T}) on the curated output and a call to
#' \code{extend_consensus()} to generate extended MSA files. All three steps
#' are chained into a single background command.
#' Skips execution if the curated library or the automatic log already exist
#' (idempotent).
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param cores Integer. Number of CPU cores for MCHelper.
#' @param buscoLib Character string. Path to the BUSCO HMM profile library
#'   (e.g. \code{"data/BUSCO_libs/diptera_odb12_ALL.hmm"}).
#' @param mchDb Character string. Path to the BLAST reference database for
#'   MCHelper.
#' @param eParam Integer. Number of nucleotides to extend each side of the
#'   element (MCHelper \code{-e} parameter). Default: 500.
#' @param xParam Integer. Number of BEE extension iterations (MCHelper
#'   \code{-x} parameter). Default: 16.
#' @param sParam Numeric. Maximum percentage of sequence length covered by
#'   single-sequence repeats (MCHelper \code{-s} parameter). Default: 60.
#'
#' @return Called for its side effects (launches background process).
#'   Invisibly \code{FALSE} if already executed.
#'
#' @seealso \code{\link{run_MCH_MI}}, \code{\link{validate_raw_lib}}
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
