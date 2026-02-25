
#' Sanitize a string to a safe filename-compatible format
#'
#' Replaces any character that is not alphanumeric or a period with a period,
#' producing a safe string for use as a directory or file name component.
#'
#' @param x Character string to sanitize.
#'
#' @return A sanitized character string.
#'
#' @examples
#' sanitize_name("My Sample (v2)!")  # "My.Sample..v2.."
sanitize_name <- function(x) {
  gsub("[^A-Za-z0-9.]", ".", x)
}

#' Create a directory if it does not already exist
#'
#' A thin wrapper around \code{dir.create()} that silently skips creation
#' when the directory is already present.
#'
#' @param path Character string. Directory path to create.
#'
#' @return Called for its side effect. Invisibly \code{NULL}.
ensure_dir <- function(path) {
  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
}

#' Validate a FASTA object for basic integrity
#'
#' Checks that a \code{DNAStringSet} is non-empty and has no duplicate
#' sequence identifiers.
#'
#' @param fasta A \code{DNAStringSet} object.
#'
#' @return \code{TRUE} invisibly on success. Throws an error if the FASTA is
#'   empty or contains duplicated IDs.
#'
#' @seealso \code{\link{validateTELibrary}}
validateFasta <- function(fasta) {
  
  if (length(fasta) == 0) {
    stop("FASTA is empty.")
  }
  
  if (anyDuplicated(names(fasta))) {
    stop("FASTA contains duplicated sequence IDs.")
  }
  
  invisible(TRUE)
}

#' Clean a genome FASTA for use with TEammo
#'
#' Reads a genome assembly FASTA, replaces non-alphanumeric characters in
#' sequence IDs with underscores, and truncates IDs to 20 characters
#' (required by RepeatMasker). The cleaned sequences are written to a new
#' file.
#'
#' @param infile Character string. Path to the input FASTA file (may be
#'   gzipped).
#' @param outfile Character string. Path for the cleaned output FASTA file.
#'
#' @return A named list with:
#' \describe{
#'   \item{\code{n_sequences}}{Total number of sequences.}
#'   \item{\code{n_modified}}{Number of sequences whose IDs were changed.}
#' }
#'
#' @seealso \code{\link{clean_genome_for_teammo}}
cleanFasta <- function(infile, outfile) {
  
  dna <- readDNAStringSet(infile)
  
  old_ids <- names(dna)
  
  new_ids <- gsub("[^A-Za-z0-9_-]", "_", old_ids)
  
  #RepeatMasker restricts max id length to 50, set to 20 because with 49 it was failing
  new_ids <- substr(new_ids, start = 1, stop = 20)
  names(dna) <- new_ids
  
  writeXStringSet(dna, outfile)
  
  list(
    n_sequences = length(dna),
    n_modified  = sum(old_ids != new_ids)
  )
}

#' Validate a TE library FASTA file
#'
#' Checks that all sequence IDs in a TE library follow the required
#' TEammo/RepeatMasker format \code{<name>#<classification>} and that there
#' are no duplicate IDs.
#'
#' @param fasta A \code{DNAStringSet} containing TE consensus sequences.
#'
#' @return \code{TRUE} invisibly on success. Throws an error if any ID is
#'   malformed or duplicated.
#'
#' @examples
#' \dontrun{
#' lib <- Biostrings::readDNAStringSet("my_lib.fa")
#' validateTELibrary(lib)
#' }
validateTELibrary <- function(fasta) {
  
  ids <- names(fasta)
  
  if (!all(grepl("^.+#.+$", ids))) {
    bad <- ids[!grepl("^.+#.+$", ids)]
    stop(
      "Invalid TE library IDs.\n",
      "Expected format: name#classification\n",
      "Examples:\n",
      paste(head(bad, 5), collapse = "\n")
    )
  }
  
  if (anyDuplicated(ids)) {
    stop("TE library contains duplicated sequence IDs.")
  }
  
  invisible(TRUE)
}

#' Process a user-uploaded TE library file
#'
#' Copies the uploaded file to its destination, validates that all sequence
#' IDs conform to the \code{<name>#<classification>} format, and writes the
#' validated FASTA back to disk.
#'
#' @param libFile A list with at least a \code{datapath} element, as returned
#'   by Shiny's \code{fileInput}.
#' @param outFile Character string. Destination path for the processed library.
#'
#' @return A named list with:
#' \describe{
#'   \item{\code{n_sequences}}{Number of sequences in the library.}
#'   \item{\code{path}}{The destination path of the processed file.}
#' }
processTELibraryUpload <- function(libFile, outFile) {
  
  dest <- file.path(outFile)
  ensure_dir(dirname(dest))
  
  file.copy(libFile$datapath, dest)
  
  fasta <- readDNAStringSet(dest)
  
  validateTELibrary(fasta)
  # validateTEClassification(fasta) # optional
  
  writeXStringSet(fasta, dest)
  
  list(
    n_sequences = length(fasta),
    path = dest
  )
}

#' Validate that species and strain fields are filled in
#'
#' Shows a Shiny modal dialog if either the \code{species} or \code{strain}
#' fields are empty, and returns \code{FALSE} to prevent further processing.
#'
#' @param species Character string. Species name entered by the user.
#' @param strain Character string. Strain name entered by the user.
#' @param session Shiny session object.
#'
#' @return \code{TRUE} if both fields are non-empty; \code{FALSE} otherwise
#'   (and a modal is shown).
validateRequiredInputs <- function(species, strain, session) {
  
  if (species == "" || strain == "") {
    showModal(
      modalDialog(
        title = "Missing information",
        "Species and strain must be filled in before upload.",
        easyClose = TRUE,
        footer = modalButton("OK")
      )
    )
    return(FALSE)
  }
  
  TRUE
}



