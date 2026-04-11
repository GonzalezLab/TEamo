
#' Build Dictionary from RepeatMasker Output
#'
#' This function prepares RepeatMasker output for OneCodeToFindThemAll by
#' cleaning the output file and building a dictionary of LTR elements.
#'
#' @param rm_output Path to directory containing RepeatMasker .out file
#' @param outdir Output directory for cleaned output and dictionary files
#' @param cores Number of CPU cores to use (default: 1)
#' @param logFile Path to log file for build_dictionary.pl output
#'
#' @return NULL (side effect: creates cleaned RM output and dictionary files)
#' @export
run_onecode_dictionary <- function(
    rm_output = "genome.out"
    , outdir = NULL
    , cores = 1
    , logFile
) {
  
  if(file.exists(logFile)) {
    message("OCTFTA dictionary build, skipping----")
    return()
  }
  
  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  if (!dir.exists(rm_output)) {
    stop("RepeatMasker output file does not exist: ", rm_output)
  }
  repeatmasker_out_files <- list.files(rm_output, pattern = ".out$", full.names = TRUE)
  if (length(repeatmasker_out_files) == 0) {
    stop("No RepeatMasker .out files found in directory: ", rm_output)
  }
  if (length(repeatmasker_out_files) > 1) {
    stop(
      "Multiple RepeatMasker .out files found in directory: ",
      rm_output,
      ". Please ensure only one .out file is present. Found: ",
      paste(basename(repeatmasker_out_files), collapse = ", ")
    )
  }
  repeatmasker_out <- repeatmasker_out_files[1L]
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
    cat("Created annotation output directory:", outdir, "\n")
  }
  
  # Define intermediate file paths
  clean_out <- file.path(outdir, "RM-clean.out")
  dict_file <- file.path(outdir, "octfta_dict.txt")
  
  message("\n=== Executing OCTFTA dictionary build ===\n")
  cat("RepeatMasker output:", repeatmasker_out, "\n")
  cat("Output directory:", outdir, "\n")
  cat("Cores:", cores, "\n\n")
  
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
      command = "OneCodeToFindThemAll/build_dictionary.pl",
      args = c("--rm", clean_out),
      stdout = dict_file,
      stderr = logFile,
      wait = TRUE
    )
    
    if (result != 0) {
      stop("build_dictionary.pl failed with exit code: ", result)
    }
    
    cat("  Created dictionary:", dict_file, "\n")
    
    # Write completion message to log file for logPanelServer
    write("Dictionary building completed successfully", file = logFile, append = TRUE)
    
  })
  
}


#' Run OneCodeToFindThemAll Pipeline
#'
#' This function runs OneCodeToFindThemAll on cleaned RepeatMasker output to
#' identify and annotate transposable elements, producing CSV and GFF output files.
#'
#' @param rm_clean Path to cleaned RepeatMasker output file
#' @param dict_file Path to dictionary file created by build_dictionary.pl
#' @param outdir Output directory for OneCodeToFindThemAll results
#' @param cores Number of CPU cores to use (default: 1)
#' @param use_unknown Include unknown TEs in the analysis (default: TRUE)
#' @param strict Use strict mode for OneCode (default: TRUE)
#' @param logFile Path to log file for one_code_to_find_them_all.pl output
#' @param curator Curator name or identifier for GFF output
#'
#' @return NULL (side effect: creates CSV and GFF output files)
#' @export
run_onecode <- function(rm_clean, dict_file, outdir = NULL, cores = 1
                        , use_unknown = TRUE, strict = TRUE
                        , logFile, curator = NULL) {
  
  if(file.exists(logFile)) {
    message("OCTFTA log already executed, skipping")
    return()
  }
  
  if (is.null(outdir)) {
    stop("Output directory must be specified")
  }
  
  if (is.null(curator)) {
    stop("You must introduce a curator name or identifier!")
  }
  
  if (!file.exists(rm_clean)) {
    stop("RepeatMasker output file does not exist: ", rm_clean)
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  
  all_csv <- file.path(outdir, "all_element_sorted.csv")
  final_gff <- file.path(outdir, "element_sorted.gff")
  
  tryCatch({
    
    
    # Step 3: Run one_code_to_find_them_all.pl
    cat("Step 3: Running one_code_to_find_them_all.pl...\n")
    
    # Build arguments
    onecode_args <- c("--rm", rm_clean, "--ltr", dict_file)
    if (use_unknown) {
      onecode_args <- c(onecode_args, "--unknown")
    }
    if (strict) {
      onecode_args <- c(onecode_args, "--strict")
    }
    
    # Change to output directory before running (as per issue example)
    # setwd(outdir)
    
    result <- system2(
      command = "OneCodeToFindThemAll/one_code_to_find_them_all.pl",
      args = onecode_args,
      stdout = logFile,
      stderr = logFile,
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
            fields[5], curator, "TE", fields[6], fields[7], ".", strand, ".",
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
    cat("  Cleaned RM output:", rm_clean, "\n")
    cat("  Dictionary:", dict_file, "\n")
    cat("  All CSV:", all_csv, "\n")
    cat("  Final GFF:", final_gff, "\n\n")
    
    # Write completion message to log file for logPanelServer
    write("OneCodeToFindThemAll pipeline completed successfully", file = logFile, append = TRUE)
  })
  
  invisible(NULL)
}


