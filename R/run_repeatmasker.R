
#' Run RepeatMasker
#'
#' This function runs RepeatMasker on a genome assembly with a curated TE library
#' to identify and mask repetitive elements in the genome.
#'
#' @param genome Path to genome assembly FASTA file
#' @param library Path to curated TE library FASTA file
#' @param cores Number of CPU cores to use (default: 1)
#' @param outdir Output directory for RepeatMasker results
#' @param engine Search engine to use (default: "ncbi")
#' @param species Species name for RepeatMasker (optional)
#'
#' @return NULL (side effect: creates .out, .masked, and .tbl files in outdir)
#' @export
run_repeatmasker <- function(genome, library, cores = 1, outdir = NULL, 
                             engine = "ncbi", species = NULL) {
  

  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  # Log the command
  log_file <- file.path(outdir, "repeatmasker.log")
  
  if(file.exists(log_file)) {
    message("RM log already existing, skipping")
    return()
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
  
  
  writeLines(c(
    paste("RepeatMasker started at:", Sys.time()),
    paste("Command:", cmd)
  ), con = log_file)
  
  # Build full shell command with log redirection and completion token.
  # Use $(date) so the timestamp reflects actual completion, not launch time.
  full_cmd <- paste0(
    "conda run -n TEammo --no-capture-output ",
    cmd,
    " >> ", shQuote(log_file),
    " && echo \"RepeatMasker completed at: $(date)\" >> ", shQuote(log_file)
  )

  # Execute via bash so that shell operators (>>, &&) are interpreted correctly.
  # wait = FALSE launches the process in the background; completion is tracked
  # via the log file rather than an exit code.
  system2("bash", args = c("-lc", full_cmd), wait = FALSE)
  
  cat("RepeatMasker launched successfully; completion will be recorded in the log file\n\n")
  
  invisible(NULL)
}
