

canAddLibToDb <- function(fileNames) {
  libLog <- paste0(fileNames$teFinalNR, ".log")
  !file.exists(libLog)
}


renameFinalLibrary <- function(teLib, id1, id2, classification) {
  
  relations <- data.frame(
    seqID   = names(teLib),
    seqName = sub("#.*", "", names(teLib)),
    teClass = sub(".*#", "", names(teLib)),
    stringsAsFactors = FALSE
  )
  
  counts <- setNames(integer(length(classification)), classification)
  
  relations$dbName <- vapply(seq_len(nrow(relations)), function(i) {
    cls <- relations$teClass[i]
    counts[cls] <<- counts[cls] + 1
    paste(id1, id2, tail(strsplit(cls, "/")[[1]], 1), counts[cls], sep = "_")
  }, character(1))
  
  relations$newNames <- ifelse(
    grepl("rnd|ltr", relations$seqName),
    paste(relations$dbName, "newFamily", sep = "--"),
    relations$seqName
  )
  
  relations$newIDs <- paste(relations$newNames, relations$teClass, sep = "#")
  
  list(
    renamedLib = `names<-`(teLib, relations$newIDs),
    relations  = relations
  )
}

mergeLibraryIntoDb <- function(
    renamedLib,
    relations,
    fileNames,
    species,
    strain
) {
  
  libLog <- paste0(fileNames$teFinalNR, ".log")
  teLog  <- paste0(fileNames$teMchDb, ".log")
  
  Biostrings::writeXStringSet(renamedLib, fileNames$teFinalRenamed)
  write.table(
    relations,
    file = file.path(fileNames$teFinalMchDir,
                     paste0(species, "_", strain, "_TE-names-relation.tsv")),
    sep = "\t",
    row.names = FALSE
  )
  
  system2("gzip", c("-kf", fileNames$teMchDb))
  
  file.rename(fileNames$teMchDb, paste0(fileNames$teMchDb, "_tmp"))
  
  system2("cat", c(
    paste0(fileNames$teMchDb, "_tmp"),
    fileNames$teFinalRenamed,
    ">",
    fileNames$teMchDb
  ))
  
  system2("conda", c(
    "run -n TEammo python3",
    "mchelper-ats/tools/Curation_toolkit/curation_toolkit.py",
    "rename_duplicates",
    fileNames$teMchDb,
    fileNames$teMchDb
  ))
  
  system2("conda", c(
    "run -n TEammo makeblastdb -in",
    fileNames$teMchDb,
    "-dbtype nucl"
  ))
  
  writeLines(
    paste("Added curated library:", species, strain, Sys.Date()),
    libLog
  )
}
