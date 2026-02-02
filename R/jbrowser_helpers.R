#' Check if Annotation Pipeline has been Run
#'
#' Verifies that both RepeatMasker and OneCodeToFindThemAll have completed
#' successfully by checking for required output files in their respective
#' subdirectories.
#'
#' @param rm_dir Path to RepeatMasker output directory (RM subdirectory)
#' @param octfta_dir Path to OneCodeToFindThemAll output directory (OCTFTA subdirectory)
#'
#' @return A list with 'complete' (logical), 'message' (character), and 
#'   'missing_files' (character vector) indicating which files are missing
#' @export
check_annotation_complete <- function(rm_dir, octfta_dir) {
  
  missing_files <- character()
  
  # Check RepeatMasker output directory and files
  if (is.null(rm_dir) || !dir.exists(rm_dir)) {
    missing_files <- c(missing_files, "RepeatMasker output directory (RM)")
  } else {
    # Look for any .out file in the RepeatMasker directory
    rm_out_files <- list.files(rm_dir, pattern = "\\.out$", full.names = FALSE)
    if (length(rm_out_files) == 0) {
      missing_files <- c(missing_files, "RepeatMasker .out file")
    }
  }
  
  # Check OneCodeToFindThemAll output directory and files
  if (is.null(octfta_dir) || !dir.exists(octfta_dir)) {
    missing_files <- c(missing_files, "OneCodeToFindThemAll output directory (OCTFTA)")
  } else {
    # Check for element_sorted.gff file
    gff_file <- file.path(octfta_dir, "element_sorted.gff")
    if (!file.exists(gff_file)) {
      missing_files <- c(missing_files, "element_sorted.gff")
    }
  }
  
  # Return status
  if (length(missing_files) == 0) {
    return(list(
      complete = TRUE,
      message = "Annotation pipeline has completed successfully.",
      missing_files = character()
    ))
  } else {
    return(list(
      complete = FALSE,
      message = paste(
        "Annotation incomplete. Missing:",
        paste(missing_files, collapse = ", ")
      ),
      missing_files = missing_files
    ))
  }
}
