
getMchStatus <- function(fn){
  status <- 0
  mchDir <- fn$teOutDir
  
  # Extract strain from the path (stored in teBase)
  # teBase format: "./data/species/strain"
  strain <- basename(fn$teBase)
  
  # Check for the FINAL RM2 log file (not in RM_ temp directory)
  # When RM2 finishes, it creates strain-rmod.log in the root of rm2Dir
  finalRm2Log <- file.path(fn$rm2Dir, paste0(strain, "-rmod.log"))
  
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
      status <- 8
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
