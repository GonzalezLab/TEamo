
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
#'   \item{\code{0}}{No repeat finder output (genome uploaded but repeat finder not yet run).}
#'   \item{\code{1}}{Repeat finder tools (RM2, Heliano, ...) are currently running.}
#'   \item{\code{2}}{Repeat finder finished; raw library ready to curate.}
#'   \item{\code{3}}{Automatic curation is running (MCHelper automatic + TE-Aid MI steps).}
#'   \item{\code{4}}{Automatic curation finished; in 1st manual curation (1st MC tab).}
#'   \item{\code{5}}{Complete-models manual inspection running (2nd MC tab).}
#'   \item{\code{6}}{Incomplete-models manual inspection running (3rd MC tab).}
#'   \item{\code{7}}{All incomplete models curated; ready to run final library assembly (Finish MC tab).}
#'   \item{\code{8}}{Final library assembled and MCHelper MI started; ready to review final library (Finish MC tab).}
#'   \item{\code{9}}{Curation finished; curated library available for annotation.}
#'   \item{\code{10}}{Annotation pipeline executed.}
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
  status <- 2
  mchDir <- fn$teOutDir
  
  # Extract strain from the path (stored in teBase)
  # teBase format: "./data/species/strain"
  strain <- basename(fn$teBase)
  species <- basename(dirname(fn$teBase))
  
  # Check for the FINAL RM2 log file (not in RM_ temp directory)
  # When RM2 finishes, it creates species_strain-rmod.log in the root of rm2Dir
  finalRm2Log <- file.path(fn$rm2Dir, paste0(species, "_", strain, "-rmod.log"))
  
  if(!file.exists(finalRm2Log)) {
    # Final log doesn't exist - check if repeat finder is running
    tmpRm2 <- grep("RM_", fixed = TRUE, x = list.dirs(fn$rm2Dir, recursive = FALSE), value = TRUE)
    if(length(tmpRm2) > 0) {
      # Repeat finder still running - temporary directory exists but no final log
      warning("Repeat finder is still running for selected species and strain")
      return(1)
    }
    # No final log and no temp directory - repeat finder hasn't been run yet
    warning("There is no repeat finder log for selected species and strain")
    return(0)
  }
  
  # Final log exists - repeat finder has completed
  # Check if final library file exists
  if(!file.exists(fn$teRepeatLib)) {
    warning("Raw library file does not exist yet for selected species and strain")
    return(0)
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
    status <- 3 #MCHelper automatic module has been executed
  } 
  if (file.exists(fn$teAutoMiLog)){
    status <- 3
    logFile <- readLines(fn$teAutoMiLog)
    if(logFile[length(logFile)] == "MCHelper with TE-Aid successfully run"){
      #mchelper manual inspection finished, time to review manually
      status <- 3
    }
  }
  if (file.exists(fn$teAutoCuratedTmpLib)) {
    #manual review started or ongoing (1st MC tab)
    status <- 4
    if (length(Biostrings::readDNAStringSet(fn$teAutoCuratedTmpLib)) == 0) status <- 5
  }
  
  
  non80MiLog <- fn$te80MchLog
  if(file.exists(non80MiLog)) {
    # Complete models MI running (2nd MC tab)
    status <- 5
  }
  if (file.exists(fn$teNon80TmpLib)){
    if(length(Biostrings::readDNAStringSet(fn$teNon80TmpLib)) == 0){
      status <- 6
    }
  }
  
  if (file.exists(fn$teStandBlastLog)){
    status <- 6
  }
  
  if (file.exists(fn$teIncompleteNon80Tmp)){
    if(length(Biostrings::readDNAStringSet(fn$teIncompleteNon80Tmp)) == 0){
      status <- 7
    }
  }
  
  if (file.exists(fn$teFinalMchLog)) {
    # Final library assembled and MCHelper MI started (Finish MC tab, review ready)
    status <- 8
  }
  
  if (file.exists(fn$teFinishLog)) {
    # Curation finished; curated library available for annotation
    status <- 9
  }
  
  if (file.exists(fn$octftaLog)) {
    # Annotation pipeline has been executed
    status <- 10
  }
  
  status
}

# getMchStatus(teData, fn,selectedRow = 3)
# lapply(1:nrow(teData), function(i) getMchStatus(teData, fn, i)) %>% unlist()
