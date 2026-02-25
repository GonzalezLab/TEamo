
#' Validate a user-supplied identifier string
#'
#' Checks that the identifier is non-empty and contains only alphanumeric
#' characters or periods (no spaces or other special characters), consistent
#' with the naming convention used in FASTA headers.
#'
#' @param id Character string. The identifier to validate.
#' @param field_name Character string. Human-readable name of the field, used
#'   in error messages (e.g. \code{"ID1"}).
#'
#' @return A named list with:
#' \describe{
#'   \item{\code{valid}}{Logical. \code{TRUE} if the identifier is valid.}
#'   \item{\code{message}}{Character string describing the problem, or
#'     \code{""} if valid.}
#' }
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
  if (!grepl("^[A-Za-z0-9.]+$", id)) {
    return(list(
      valid = FALSE,
      message = paste(field_name, "can only contain alphanumeric characters (A-Z, a-z, 0-9) or points (.). No spaces or other special characters are allowed.")
    ))
  }
  
  return(list(valid = TRUE, message = ""))
}

#' Check whether the curated library can still be added to the database
#'
#' Returns \code{TRUE} if the "finish log" does not yet exist, meaning the
#' library has not yet been renamed and merged into the global TE database.
#'
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#'
#' @return Logical. \code{TRUE} if the library has not yet been submitted to
#'   the database.
#'
#' @seealso \code{\link{mergeLibraryIntoDb}}
canAddLibToDb <- function(fileNames) {
  libLog <- paste0(fileNames$teFinalNR, ".log")
  !file.exists(libLog)
}



#' Rename new TE families in the final curated library
#'
#' Assigns standardised names to sequences that did not receive an 80-80-80
#' homology hit (identified by \code{rnd} or \code{ltr} prefixes). New families
#' are named following the convention
#' \code{<ID1>_<ID2>_<TE-class>_<n>--newFamily#<CLASSIFICATION>}.
#' Sequences already in the database retain their original names.
#'
#' @param teLib A \code{DNAStringSet} containing the final curated library.
#' @param id1 Character string. First user-supplied identifier (e.g. genus
#'   abbreviation).
#' @param id2 Character string. Second user-supplied identifier (e.g. species
#'   abbreviation).
#' @param classification Character vector of TE classifications corresponding
#'   to each sequence in \code{teLib}.
#'
#' @return A named list with:
#' \describe{
#'   \item{\code{renamedLib}}{A \code{DNAStringSet} with updated sequence
#'     names.}
#'   \item{\code{relations}}{A data frame mapping original IDs to new names,
#'     with columns \code{seqID}, \code{seqName}, \code{teClass},
#'     \code{dbName}, \code{newNames}, and \code{newIDs}.}
#' }
#'
#' @seealso \code{\link{mergeLibraryIntoDb}}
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

#' Merge the curated TE library into the global database
#'
#' Writes the renamed library to disk, saves the name-correspondence table,
#' backs up the current database, appends the new sequences, removes duplicate
#' IDs with the Curation Toolkit, and rebuilds the BLAST index. A finish-log
#' file is written on success to prevent re-execution.
#'
#' @param renamedLib A \code{DNAStringSet} returned by
#'   \code{renameFinalLibrary()}.
#' @param relations Data frame returned by \code{renameFinalLibrary()}.
#' @param fileNames Named list of file paths as returned by
#'   \code{updateFileNames()}.
#' @param species Character string. Species name.
#' @param strain Character string. Strain name.
#' @param finishLog Character string. Path to the finish log file written on
#'   successful completion.
#'
#' @return Called for its side effects. Invisibly \code{NULL}.
#'
#' @seealso \code{\link{renameFinalLibrary}}, \code{\link{canAddLibToDb}}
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
