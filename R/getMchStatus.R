
#' Get the current MCHelper curation pipeline status for a sample
#'
#' Inspects the file system to determine how far the curation pipeline has
#' progressed for the selected species/strain and returns an integer status
#' code. Status codes are used throughout the app to enable or disable UI
#' elements and to show the correct curation step.
#'
#' @param fn Named list of file paths as returned by \code{updateFileNames()}.
#'
#' @return An integer status code:
#' \describe{
#'   \item{\code{-2}}{RepeatModeler2 is currently running.}
#'   \item{\code{-1}}{No RM2 output found (RM2 not yet run).}
#'   \item{\code{0}}{RM2 finished; curation not yet started.}
#'   \item{\code{1}}{MCHelper automatic curation log exists.}
#'   \item{\code{2}}{MCHelper TE-Aid MI log exists.}
#'   \item{\code{3}}{MCHelper TE-Aid MI finished successfully.}
#'   \item{\code{4}}{Temporary curated library created (MI started).}
#'   \item{\code{5}}{All automatic-curation sequences inspected (MI empty).}
#'   \item{\code{6}}{Complete-models MI log exists.}
#'   \item{\code{9}}{Complete-models MI empty or standby BLAST 70-70-70 log exists (ready for incomplete-models step).}
#'   \item{\code{10}}{All incomplete non-808080 sequences inspected (MI empty).}
#'   \item{\code{11}}{Finish-curation log exists (pipeline complete).}
#' }
#'
#' @details
#' Also creates the MCHelper output directory if it does not yet exist, and
#' generates the clean families FASTA (\code{teCleanLib}) by removing
#' Satellite, Simple_repeat, tRNA, rRNA, Retroposon, snRNA, and scRNA entries
#' from the raw library if the file is absent.
#'
#' @seealso \code{\link{updateFileNames}}, \code{\link{loadLibs}}
getMchStatus <- function(fn){
  status <- 0
  mchDir <- fn$teOutDir
  
  # Extract strain from the path (stored in teBase)
  # teBase format: "./data/species/strain"
  strain <- basename(fn$teBase)
  species <- basename(dirname(fn$teBase))
  
  # Check for the FINAL RM2 log file (not in RM_ temp directory)
  # When RM2 finishes, it creates strain-rmod.log in the root of rm2Dir
  finalRm2Log <- file.path(fn$rm2Dir, paste0(species, "_", strain, "-rmod.log"))
  
  if(!file.exists(finalRm2Log)) {
    # Final log doesn't exist - check if RM2 is running
    tmpRm2 <- grep("RM_", fixed = TRUE, x = list.dirs(fn$rm2Dir, recursive = FALSE), value = TRUE)
    if(length(tmpRm2) > 0) {
      # RM2 is still running - temporary directory exists but no final log
      warning("RM2 is still running for selected species and strain")
      return(-2)
    }
    # No final log and no temp directory - RM2 hasn't been run yet
    warning("There is no RM2 log for selected species and strain")
    return(-1)
  }
  
  # Final log exists - RM2 has completed
  # Check if final library file exists
  if(!file.exists(fn$teRepeatLib)) {
    warning("Raw library file does not exist yet for selected species and strain")
    return(-1)
  }
  
  teRepeatLib <- Biostrings::readDNAStringSet(fn$teRepeatLib)
  
  if(!dir.exists(mchDir)) {
    dir.create(mchDir, recursive = TRUE);cat("Output folder created:", mchDir, "\n")
  }else{cat("Output dir already existing:", mchDir, "\n")}
  
  teCleanFile <- fn$teCleanLib
  #create clean families if they do not exist
  if(file.exists(teCleanFile)){
    cat("Clean lib already existing:", teCleanFile, "\n")
  } else {
    ### Preparing input
    #we need to exclude some TE families as MCHelper does not manage them
    teCleanLib <- teRepeatLib[!grepl(pattern = "Satellite|Simple_repeat|tRNA|rRNA|Retroposon|snRNA|scRNA", x = names(teRepeatLib))]
    Biostrings::writeXStringSet(teCleanLib, filepath = teCleanFile)
  }
  
  if(file.exists(fn$teAutoMchLog)){
    status <- 1 #MCHelper automatic module has been executed
  } 
  if (file.exists(fn$teAutoMiLog)){
    status <- 2
    logFile <- readLines(fn$teAutoMiLog)
    if(logFile[length(logFile)] == "MCHelper with TE-Aid successfully run"){
      #mchelper manual inspection finished, time to review manually
      status <- 3
    }
  }
  if (file.exists(fn$teAutoCuratedTmpLib)) {
    #manual review started
    status <- 4
    if (length(Biostrings::readDNAStringSet(fn$teAutoCuratedTmpLib)) == 0) {
      status <- 5
    }
  }
  
  non80MiLog <- fn$te80MchLog
  if(file.exists(non80MiLog)) {
    # Complete models under execution
    status <- 6
    logFile <- readLines(non80MiLog)
    # Freezes the app when running for first time complete models, not sure why. I think that is bc logFile does not exist
    # if (tail(logFile, 1) == "MCHelper with TE-Aid successfully run") {
    #   status <- 7
    # }
  }
  if (file.exists(fn$teNon80TmpLib)){
    if(length(Biostrings::readDNAStringSet(fn$teNon80TmpLib)) == 0){
      status <- 9
    }
  }
  
  if (file.exists(fn$teStandBlastLog)){
    status <- 9
  }
  
  if (file.exists(fn$teIncompleteNon80Tmp)){
    if(length(Biostrings::readDNAStringSet(fn$teIncompleteNon80Tmp)) == 0){
      status <- 10
    }
  }
  if (file.exists(fn$teFinishLog)) {
    status <- 11
  }
  status
}

# getMchStatus(teData, fn,selectedRow = 3)
# lapply(1:nrow(teData), function(i) getMchStatus(teData, fn, i)) %>% unlist()
