
#' Run OneCodeToFindThemAll (Stub Function)
#'
#' This is a placeholder function for running OneCodeToFindThemAll on RepeatMasker output.
#' Replace this with actual OneCodeToFindThemAll execution logic.
#'
#' @param genome Path to genome assembly FASTA file
#' @param repeatmasker_out Path to RepeatMasker output file
#' @param outdir Output directory for OneCodeToFindThemAll results
#' @param cores Number of CPU cores to use
#'
#' @return NULL (side effect: creates output files in outdir)
#' @export
run_onecode_stub <- function(genome, repeatmasker_out, outdir = NULL, cores = 1) {
  
  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
    cat("Created annotation output directory:", outdir, "\n")
  }
  
  cat("\n=== OneCodeToFindThemAll Stub Function ===\n")
  cat("This is a placeholder for OneCodeToFindThemAll execution\n")
  cat("Parameters:\n")
  cat("  Genome:", genome, "\n")
  cat("  RepeatMasker output:", repeatmasker_out, "\n")
  cat("  Cores:", cores, "\n")
  cat("  Output directory:", outdir, "\n")
  
  # TODO: Replace with actual OneCodeToFindThemAll command
  # Example command structure:
  # system(paste(
  #   "OneCodeToFindThemAll",
  #   "-g", genome,
  #   "-rm", repeatmasker_out,
  #   "-o", outdir,
  #   "-t", cores
  # ))
  
  # Create a dummy output file for testing
  dummy_out <- file.path(outdir, "onecode.gff")
  writeLines(c(
    "##gff-version 3",
    "# OneCodeToFindThemAll output (stub)",
    paste("# Generated at:", Sys.time()),
    "# Replace this with actual OneCodeToFindThemAll output"
  ), con = dummy_out)
  
  cat("OneCodeToFindThemAll stub completed\n")
  cat("Output file created:", dummy_out, "\n\n")
  
  invisible(NULL)
}

#' Run OneCodeToFindThemAll with actual execution
#'
#' This function runs OneCodeToFindThemAll on RepeatMasker output to identify
#' and annotate transposable elements in the genome.
#' Use this function once OneCodeToFindThemAll is properly configured in the environment.
#'
#' @param genome Path to genome assembly FASTA file
#' @param repeatmasker_out Path to RepeatMasker .out file
#' @param outdir Output directory for OneCodeToFindThemAll results
#' @param cores Number of CPU cores to use
#' @param min_length Minimum TE length to report (default: 80)
#' @param max_distance Maximum distance between nested TEs (default: 5000)
#'
#' @return NULL (side effect: creates output files in outdir)
#' @export
run_onecode <- function(genome, repeatmasker_out, outdir = NULL, cores = 1,
                        min_length = 80, max_distance = 5000) {
  
  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  if (!file.exists(genome)) {
    stop("Genome file does not exist: ", genome)
  }
  
  if (!file.exists(repeatmasker_out)) {
    stop("RepeatMasker output file does not exist: ", repeatmasker_out)
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  
  # Check if OneCodeToFindThemAll is available
  # Note: The actual command name may vary depending on installation
  onecode_check <- system("which OneCodeToFindThemAll", intern = TRUE, 
                          ignore.stderr = TRUE)
  if (length(onecode_check) == 0) {
    # Try alternative names
    onecode_check <- system("which onecode", intern = TRUE, ignore.stderr = TRUE)
    if (length(onecode_check) == 0) {
      stop("OneCodeToFindThemAll is not available in PATH. Please install OneCodeToFindThemAll.")
    }
  }
  
  cat("\n=== Running OneCodeToFindThemAll ===\n")
  cat("Genome:", genome, "\n")
  cat("RepeatMasker output:", repeatmasker_out, "\n")
  cat("Cores:", cores, "\n")
  cat("Output directory:", outdir, "\n\n")
  
  # Build OneCodeToFindThemAll command
  # Note: Adjust command structure based on actual OneCodeToFindThemAll interface
  cmd <- paste(
    "OneCodeToFindThemAll",
    "-g", genome,
    "-rm", repeatmasker_out,
    "-o", outdir,
    "-t", cores,
    "-minlen", min_length,
    "-maxdist", max_distance
  )
  
  # Log the command
  log_file <- file.path(outdir, "onecode.log")
  writeLines(c(
    paste("OneCodeToFindThemAll started at:", Sys.time()),
    paste("Command:", cmd)
  ), con = log_file)
  
  # Execute OneCodeToFindThemAll
  result <- system(cmd, intern = FALSE)
  
  if (result != 0) {
    stop("OneCodeToFindThemAll failed with exit code: ", result)
  }
  
  # Append completion message to log
  write(paste("OneCodeToFindThemAll completed at:", Sys.time()), 
        file = log_file, append = TRUE)
  
  cat("OneCodeToFindThemAll completed successfully\n\n")
  
  invisible(NULL)
}
