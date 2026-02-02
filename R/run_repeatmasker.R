
#' Run RepeatMasker
#'
#' This function runs RepeatMasker on a genome assembly with a curated TE library.
#' It executes the actual RepeatMasker command with default parameters.
#'
#' @param genome Path to genome assembly FASTA file
#' @param library Path to curated TE library FASTA file
#' @param cores Number of CPU cores to use (default: 1)
#' @param outdir Output directory for RepeatMasker results
#' @param engine Search engine to use (default: "rmblast")
#'
#' @return NULL (side effect: creates output files in outdir)
#' @export

#' Run RepeatMasker with actual execution
#'
#' This function runs RepeatMasker on a genome assembly with a curated TE library.
#' Use this function once RepeatMasker is properly configured in the environment.
#'
#' @param genome Path to genome assembly FASTA file
#' @param library Path to curated TE library FASTA file
#' @param cores Number of CPU cores to use
#' @param outdir Output directory for RepeatMasker results
#' @param engine Search engine to use (default: "ncbi")
#' @param species Species name for RepeatMasker (optional)
#'
#' @return NULL (side effect: creates output files in outdir)
#' @export
run_repeatmasker <- function(genome, library, cores = 1, outdir = NULL, 
                             engine = "ncbi", species = NULL) {
  
  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  if (!file.exists(genome)) {
    stop("Genome file does not exist: ", genome)
  }
  
  if (!file.exists(library)) {
    stop("Library file does not exist: ", library)
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  
  # Check if RepeatMasker is available
  # rm_check <- system("which RepeatMasker", intern = TRUE, ignore.stderr = TRUE)
  # if (length(rm_check) == 0) {
  #   stop("RepeatMasker is not available in PATH. Please install RepeatMasker.")
  # }
  
  cat("\n=== Running RepeatMasker ===\n")
  cat("Genome:", genome, "\n")
  cat("Library:", library, "\n")
  cat("Cores:", cores, "\n")
  cat("Output directory:", outdir, "\n\n")
  
  # Build RepeatMasker command
  cmd <- paste(
    "RepeatMasker",
    "-pa", cores,
    "-lib", library,
    "-dir", outdir,
    "-gff",
    "-xsmall",
    "-engine", engine
  )
  
  # Add species if specified
  if (!is.null(species)) {
    cmd <- paste(cmd, "-species", species)
  }
  
  cmd <- paste(cmd, genome)
  
  # Log the command
  log_file <- file.path(outdir, "repeatmasker.log")
  writeLines(c(
    paste("RepeatMasker started at:", Sys.time()),
    paste("Command:", cmd)
  ), con = log_file)
  
  # Execute RepeatMasker
  result <- system2(
    "conda"
    , args = c(
      "run -n TEammo --no-capture-output",
      cmd
    )
  )
  
  if (result != 0) {
    stop("RepeatMasker failed with exit code: ", result)
  }
  
  # Append completion message to log
  write(paste("RepeatMasker completed at:", Sys.time()), 
        file = log_file, append = TRUE)
  
  cat("RepeatMasker completed successfully\n\n")
  
  invisible(NULL)
}
