
validateIdInput <- function(id, field_name) {
  # Check if the ID is empty or only whitespace
  if (is.null(id) || trimws(id) == "") {
    return(list(
      valid = FALSE,
      message = paste(field_name, "cannot be empty.")
    ))
  }
  
  # Check if the ID contains only alphanumeric characters and underscores
  # Underscores are allowed to be consistent with sanitize_name() function
  # and to support common naming conventions in FASTA headers
  if (!grepl("^[A-Za-z0-9_]+$", id)) {
    return(list(
      valid = FALSE,
      message = paste(field_name, "can only contain alphanumeric characters (A-Z, a-z, 0-9) and underscores (_). No spaces or other special characters are allowed.")
    ))
  }
  
  return(list(valid = TRUE, message = ""))
}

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
    , finishLog
) {
  
  extendedDbPath <- "./data/db/allDatabases.clustered_rename.fa"
  ensure_dir(dirname(extendedDbPath))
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
    extendedDbPath
  ))
  
  system2("conda", c(
    "run -n TEammo python3",
    "Curation_toolkit/curation_toolkit.py",
    "rename_duplicates",
    extendedDbPath,
    extendedDbPath
  ))
  
  system2("conda", c(
    "run -n TEammo makeblastdb -in",
    extendedDbPath,
    "-dbtype nucl"
  ))
  
  writeLines(
    paste("Added curated library:", species, strain, Sys.Date()),
    finishLog
  )
}
