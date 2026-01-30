
#' Run OneCodeToFindThemAll
#'
#' This function runs OneCodeToFindThemAll on RepeatMasker output to identify
#' and annotate transposable elements. It performs post-processing and runs
#' the OneCode pipeline with default parameters.
#'
#' @param genome Path to genome assembly FASTA file
#' @param repeatmasker_out Path to RepeatMasker output file (.out file)
#' @param outdir Output directory for OneCodeToFindThemAll results
#' @param cores Number of CPU cores to use (default: 1)
#' @param use_unknown Include unknown TEs in the analysis (default: TRUE)
#' @param strict Use strict mode for OneCode (default: TRUE)
#'
#' @return NULL (side effect: creates output files in outdir)
#' @export
run_onecode_stub <- function(genome, repeatmasker_out, outdir = NULL, cores = 1, 
                              use_unknown = TRUE, strict = TRUE) {
  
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
    cat("Created annotation output directory:", outdir, "\n")
  }
  
  cat("\n=== Running OneCodeToFindThemAll Pipeline ===\n")
  cat("RepeatMasker output:", repeatmasker_out, "\n")
  cat("Output directory:", outdir, "\n")
  cat("Cores:", cores, "\n\n")
  
  # Get the base name of the RepeatMasker output file
  rm_basename <- basename(repeatmasker_out)
  
  # Define intermediate file paths
  clean_out <- file.path(outdir, paste0(tools::file_path_sans_ext(rm_basename), "_RM-clean.out"))
  dict_file <- file.path(outdir, "dict.txt")
  all_csv <- file.path(outdir, "all_element_sorted.csv")
  final_gff <- file.path(outdir, "element_sorted.gff")
  
  # Set up working directory restoration at the start
  old_wd <- getwd()
  on.exit(setwd(old_wd), add = TRUE)
  
  tryCatch({
    # Step 1: Post-process RepeatMasker output
    cat("Step 1: Cleaning RepeatMasker output...\n")
    
    # Read the file content
    rm_content <- readLines(repeatmasker_out)
    
    # Apply sed-like substitutions
    rm_content <- gsub("CLASSII/", "", rm_content)
    rm_content <- gsub("CLASSI/", "", rm_content)
    rm_content <- gsub("TIR", "DNA", rm_content)
    
    # Write cleaned content
    writeLines(rm_content, clean_out)
    
    cat("  Created cleaned output:", clean_out, "\n")
    
    # Step 2: Build dictionary
    cat("Step 2: Building dictionary...\n")
    result <- system2(
      command = "build_dictionary.pl",
      args = c("--rm", clean_out),
      stdout = dict_file,
      stderr = TRUE,
      wait = TRUE
    )
    
    if (result != 0) {
      stop("build_dictionary.pl failed with exit code: ", result)
    }
    
    cat("  Created dictionary:", dict_file, "\n")
    
    # Step 3: Run one_code_to_find_them_all.pl
    cat("Step 3: Running one_code_to_find_them_all.pl...\n")
    
    # Build arguments
    onecode_args <- c("--rm", clean_out, "--ltr", dict_file)
    if (use_unknown) {
      onecode_args <- c(onecode_args, "--unknown")
    }
    if (strict) {
      onecode_args <- c(onecode_args, "--strict")
    }
    
    # Change to output directory before running (as per issue example)
    setwd(outdir)
    
    result <- system2(
      command = "one_code_to_find_them_all.pl",
      args = onecode_args,
      stdout = TRUE,
      stderr = TRUE,
      wait = TRUE
    )
    
    # Get exit status from the status attribute
    exit_status <- if (is.null(attr(result, "status"))) 0 else attr(result, "status")
    
    if (exit_status != 0) {
      stop("one_code_to_find_them_all.pl failed with exit code: ", exit_status)
    }
    
    # Step 4: Concatenate CSV outputs
    cat("Step 4: Concatenating CSV outputs...\n")
    
    # Find all *elem_sorted.csv files in the output directory
    csv_files <- list.files(outdir, pattern = "elem_sorted\\.csv$", full.names = TRUE)
    
    if (length(csv_files) == 0) {
      stop("No *elem_sorted.csv files found in output directory. OneCode pipeline may have failed.")
    }
    
    # Read all CSV files and concatenate them
    all_lines <- character()
    first_file <- TRUE
    for (csv_file in csv_files) {
      lines <- readLines(csv_file)
      # Skip header for all files except the first one
      if (!first_file && length(lines) > 0) {
        lines <- lines[-1]
      }
      first_file <- FALSE
      all_lines <- c(all_lines, lines)
    }
    
    # Write concatenated content
    writeLines(all_lines, all_csv)
    
    cat("  Created concatenated CSV:", all_csv, "\n")
    
    # Step 5: Generate final GFF file
    cat("Step 5: Generating final GFF file...\n")
    
    # Read the CSV file (skip first line) and filter for lines starting with ###
    csv_lines <- readLines(all_csv)
    if (length(csv_lines) > 1) {
      csv_lines <- csv_lines[-1]  # Skip header
    }
    
    # Filter lines starting with ###
    filtered_lines <- csv_lines[grepl("^###", csv_lines)]
    
    if (length(filtered_lines) == 0) {
      stop("No lines starting with ### found in CSV output. OneCode output format may be unexpected.")
    }
    
     # Process each line to create GFF format
     gff_lines <- character()
     for (line in filtered_lines) {
       fields <- strsplit(line, "\\s+")[[1]]
       if (length(fields) >= 11) {
         # Validate that required fields are non-empty
         if (nzchar(fields[5]) && nzchar(fields[6]) && nzchar(fields[7]) && 
             nzchar(fields[9]) && nzchar(fields[10]) && nzchar(fields[11])) {
           # Format: $5, "ATS", "TE", $6, $7, ".", strand, ".", "TE_id="$10";TE_family="$11
           # Source "ATS" indicates Automated TE Annotation System
           # Feature type "TE" indicates Transposable Element
           strand <- ifelse(fields[9] == "+", "+", "-")
           gff_line <- paste(
             fields[5], "ATS", "TE", fields[6], fields[7], ".", strand, ".",
             paste0("TE_id=", fields[10], ";TE_family=", fields[11]),
             sep = "\t"
           )
           gff_lines <- c(gff_lines, gff_line)
         }
       }
     }
    
    # Write GFF output
    writeLines(gff_lines, final_gff)
    
    cat("  Created GFF file:", final_gff, "\n")
    
    cat("\nOneCodeToFindThemAll pipeline completed successfully\n")
    cat("Output files:\n")
    cat("  Cleaned RM output:", clean_out, "\n")
    cat("  Dictionary:", dict_file, "\n")
    cat("  All CSV:", all_csv, "\n")
    cat("  Final GFF:", final_gff, "\n\n")
  })
  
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
