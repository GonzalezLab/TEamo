
# ---- helpers ----
sanitize_name <- function(x) {
  gsub("[^A-Za-z0-9.]", ".", x)
}

ensure_dir <- function(path) {
  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
}

validateFasta <- function(fasta) {
  
  if (length(fasta) == 0) {
    stop("FASTA is empty.")
  }
  
  if (anyDuplicated(names(fasta))) {
    stop("FASTA contains duplicated sequence IDs.")
  }
  
  invisible(TRUE)
}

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



