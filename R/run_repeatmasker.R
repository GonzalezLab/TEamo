
#' Run RepeatMasker (Stub Function)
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
run_repeatmasker_stub <- function(genome, library, cores = 1, outdir = NULL, engine = "rmblast") {
  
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
    cat("Created annotation output directory:", outdir, "\n")
  }
  
  cat("\n=== Running RepeatMasker ===\n")
  cat("Genome:", genome, "\n")
  cat("Library:", library, "\n")
  cat("Cores:", cores, "\n")
  cat("Engine:", engine, "\n")
  cat("Output directory:", outdir, "\n\n")
  
  # Define log file path
  log_file <- file.path(outdir, "RM.log")
  
  # Build RepeatMasker command using system2
  # Parameters based on issue requirements:
  # -pa: number of parallel processors
  # -s: slow search (more sensitive)
  # -a: write alignments in .align output file
  # gff: create GFF output
  # -no_is: skip bacterial insertion element check
  # -e: search engine (rmblast)
  # -lib: custom library
  # -dir: output directory
  
  tryCatch({
    # Redirect stdout and stderr to log file
    result <- system2(
      command = "RepeatMasker",
      args = c(
        "-pa", as.character(cores),
        "-s",
        "-a",
        "-gff",
        "-no_is",
        "-e", engine,
        "-lib", library,
        "-dir", outdir,
        genome
      ),
      stdout = log_file,
      stderr = log_file,
      wait = TRUE
    )
    
    if (result != 0) {
      stop("RepeatMasker failed with exit code: ", result, 
           ". Check log file: ", log_file)
    }
    
    # RepeatMasker creates output files based on the genome filename
    # Find the .out file and create a standard name for it
    genome_basename <- basename(genome)
    expected_out <- file.path(outdir, paste0(genome_basename, ".out"))
    standard_out <- file.path(outdir, "repeatmasker.out")
    
    # Check if the output file exists
    if (file.exists(expected_out)) {
      # Copy to standard name if it doesn't already exist or is different
      if (!file.exists(standard_out) || expected_out != standard_out) {
        file.copy(expected_out, standard_out, overwrite = TRUE)
        cat("Created standard output file:", standard_out, "\n")
      }
    } else {
      # Try to find any .out file in the output directory
      out_files <- list.files(outdir, pattern = "\\.out$", full.names = TRUE)
      if (length(out_files) > 0) {
        file.copy(out_files[1], standard_out, overwrite = TRUE)
        cat("Found and copied output file:", out_files[1], "to", standard_out, "\n")
      } else {
        warning("No RepeatMasker .out file found in output directory")
      }
    }
    
    cat("RepeatMasker completed successfully\n")
    cat("Output directory:", outdir, "\n")
    cat("Log file:", log_file, "\n\n")
    
  }, error = function(e) {
    stop("RepeatMasker execution failed: ", e$message)
  })
  
  invisible(NULL)
}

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
  rm_check <- system("which RepeatMasker", intern = TRUE, ignore.stderr = TRUE)
  if (length(rm_check) == 0) {
    stop("RepeatMasker is not available in PATH. Please install RepeatMasker.")
  }
  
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
  result <- system(cmd, intern = FALSE)
  
  if (result != 0) {
    stop("RepeatMasker failed with exit code: ", result)
  }
  
  # Append completion message to log
  write(paste("RepeatMasker completed at:", Sys.time()), 
        file = log_file, append = TRUE)
  
  cat("RepeatMasker completed successfully\n\n")
  
  invisible(NULL)
}
