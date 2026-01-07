
getMchStatus <- function(fileNames){
  mchDir <- fileNames$teOutDir
  fileNames$teRepeatLib
  teRepeatLib <- Biostrings::readDNAStringSet(fileNames$teRepeatLib)
  
  if(!dir.exists(mchDir)) {
    dir.create(mchDir, recursive = TRUE);cat("Output folder created:", mchDir, "\n")
  }else{cat("Output dir already existing:", mchDir, "\n")}
  
  teCleanFile <- fileNames$teCleanLib
  #create clean families if they do not exist
  if(file.exists(teCleanFile)){
    cat("Clean lib already existing:", teCleanFile, "\n")
  } else {
    ### Preparing input
    #we need to exclude some TE families as MCHelper does not manage them
    teCleanLib <- teRepeatLib[!grepl(pattern = "Satellite|Simple_repeat|tRNA|rRNA|Retroposon|snRNA|scRNA", x = names(teRepeatLib))]
    Biostrings::writeXStringSet(teCleanLib, filepath = teCleanFile)
  }
  
  status <- 0
  if(file.exists(fileNames$teAutoMchLog)){
    status <- 1 #MCHelper automatic module has been executed
  } 
  if (file.exists(fileNames$teAutoMiLog)){
    status <- 2
    logFile <- readLines(fileNames$teAutoMiLog)
    if(logFile[length(logFile)] == "MCHelper with TE-Aid successfully run"){
      #mchelper manual inspection finished, time to review manually
      status <- 3
    }
  }
  if (file.exists(fileNames$teAutoCuratedTmpLib)) {
    #manual review started
    status <- 4
    if (length(Biostrings::readDNAStringSet(fileNames$teAutoCuratedTmpLib)) == 0) {
      status <- 5
    }
  }
  non80MiLog <- fileNames$te80MchLog
  if(file.exists(non80MiLog)) {
    # Complete models under execution
    status <- 6
    logFile <- readLines(non80MiLog)
    if (logFile[length(logFile)] == "MCHelper with TE-Aid successfully run") {
      status <- 7
    }
  }
  if (file.exists(fileNames$teNon80TmpLib)){
    if(length(Biostrings::readDNAStringSet(fileNames$teNon80TmpLib)) == 0){
      status <- 8
    }
  }
  
  if (file.exists(fileNames$teStandBlastLog)){
    status <- 9
  }
  
  # if (file.exists(fileNames$teIncompleteNon80Tmp)){
  #   if(length(Biostrings::readDNAStringSet(fileNames$teIncompleteNon80Tmp)) == 0){
  #     status <- 9
  #   }
  # }
  status
}

# getMchStatus(teData, fileNames,selectedRow = 3)
# lapply(1:nrow(teData), function(i) getMchStatus(teData, fileNames, i)) %>% unlist()
