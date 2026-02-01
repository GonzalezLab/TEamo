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


#' Convert File Path to HTTP URL for Shiny
#'
#' Converts an absolute file path to an HTTP URL that can be accessed
#' through Shiny's resource path system.
#'
#' @param file_path Absolute path to a file in the data directory
#'
#' @return HTTP URL string for accessing the file through Shiny
#' @export
convert_path_to_url <- function(file_path) {
  # Normalize the path to handle different OS path formats
  file_path <- normalizePath(file_path, mustWork = FALSE)
  
  # Get the absolute data directory path
  data_dir <- normalizePath("./data", mustWork = FALSE)
  
  # Check if the file is within the data directory
  if (!grepl(paste0("^", gsub("\\\\", "\\\\\\\\", data_dir)), file_path)) {
    stop("File must be within the data directory: ", file_path)
  }
  
  # Extract the relative path from data directory
  # Remove the data_dir prefix and any leading separators
  rel_path <- sub(paste0("^", gsub("\\\\", "\\\\\\\\", data_dir)), "", file_path)
  rel_path <- sub("^[\\/\\\\]+", "", rel_path)
  
  # Convert to URL with forward slashes
  rel_path <- gsub("\\\\", "/", rel_path)
  
  # Build the URL using the resource path (no leading slash)
  url <- paste0("genome_data/", rel_path)
  
  return(url)
}


#' Create JBrowseR Assembly Configuration
#'
#' Creates assembly configuration for JBrowseR from a genome FASTA file.
#'
#' @param genome_file Path to the genome assembly FASTA file
#' @param assembly_name Name for the assembly (defaults to basename without extension)
#'
#' @return A JBrowseR assembly object
#' @export
create_jbrowse_assembly <- function(genome_file, assembly_name = NULL) {
  
  if (!file.exists(genome_file)) {
    stop("Genome file does not exist: ", genome_file)
  }
  
  # Use basename without extension if name not provided
  if (is.null(assembly_name)) {
    assembly_name <- tools::file_path_sans_ext(basename(genome_file))
  }
  
  # Convert absolute path to HTTP URL for Shiny resource path
  # Assumes data files are in ./data directory and resource path "genome_data" is set
  genome_url <- convert_path_to_url(genome_file)
  
  # Check if genome file is bgzipped
  is_bgzipped <- grepl("\\.gz$", genome_file, ignore.case = TRUE)
  
  # Create assembly using JBrowseR's assembly() function
  assembly_obj <- JBrowseR::assembly(
    genome_url,
    bgzip = is_bgzipped,
    aliases = c(assembly_name)
  )
  
  return(assembly_obj)
}


#' Create JBrowseR GFF Track
#'
#' Creates track configuration for displaying GFF3 annotations in JBrowseR.
#'
#' @param gff_file Path to the GFF3 annotation file
#' @param track_id Unique identifier for the track
#' @param assembly_obj JBrowseR assembly object
#' @param track_name Display name for the track (optional)
#'
#' @return A JBrowseR track object
#' @export
create_jbrowse_gff_track <- function(gff_file, track_id, assembly_obj, 
                                      track_name = NULL) {
  
  if (!file.exists(gff_file)) {
    stop("GFF file does not exist: ", gff_file)
  }
  
  # Use track_id as name if not provided
  if (is.null(track_name)) {
    track_name <- track_id
  }
  
  # Convert absolute path to HTTP URL for Shiny resource path
  gff_url <- convert_path_to_url(gff_file)
  
  # Create track using JBrowseR's track_feature() function
  track_obj <- JBrowseR::track_feature(
    gff_url,
    assembly_obj
  )
  
  return(track_obj)
}


#' Initialize JBrowseR Instance for Annotation Results
#'
#' Sets up a complete JBrowseR instance with genome assembly and 
#' TE annotation tracks.
#'
#' @param genome_file Path to genome assembly FASTA file
#' @param gff_file Path to OneCodeToFindThemAll GFF output
#' @param assembly_name Name for the assembly (optional)
#'
#' @return A list with assembly, tracks, and default_session for JBrowseR
#' @export
initialize_jbrowse_annotation <- function(genome_file, gff_file, 
                                          assembly_name = NULL) {
  
  # Validate input files
  if (!file.exists(genome_file)) {
    stop("Genome file does not exist: ", genome_file)
  }
  
  if (!file.exists(gff_file)) {
    stop("GFF annotation file does not exist: ", gff_file)
  }
  
  # Check for indexed FASTA (required for JBrowse2)
  fai_file <- paste0(genome_file, ".fai")
  if (!file.exists(fai_file)) {
    warning("FASTA index file (.fai) not found. Attempting to create index...")
    
    # Check if Rsamtools is available
    if (!requireNamespace("Rsamtools", quietly = TRUE)) {
      stop("Rsamtools package not available. Please install it using:\n",
           "  BiocManager::install('Rsamtools')\n",
           "Or manually index the FASTA file using:\n",
           "  samtools faidx ", genome_file)
    }
    
    # Try to create index
    tryCatch({
      Rsamtools::indexFa(genome_file)
      
      # Verify index was created
      if (!file.exists(fai_file)) {
        stop("Index file was not created at expected location: ", fai_file)
      }
      
      message("Successfully created FASTA index: ", fai_file)
      
    }, error = function(e) {
      stop("Failed to create FASTA index. Error: ", e$message,
           "\nPlease manually index the FASTA file using:\n",
           "  samtools faidx ", genome_file)
    })
  }
  
  # Get assembly name
  if (is.null(assembly_name)) {
    assembly_name <- tools::file_path_sans_ext(basename(genome_file))
  }
  
  # Create assembly using JBrowseR
  assembly_obj <- create_jbrowse_assembly(genome_file, assembly_name)
  
  # Create TE annotation track
  te_track <- create_jbrowse_gff_track(
    gff_file = gff_file,
    track_id = "te_annotation",
    assembly_obj = assembly_obj,
    track_name = "TE Annotation (OneCodeToFindThemAll)"
  )
  
  # Wrap tracks in JBrowseR tracks() function
  tracks_obj <- JBrowseR::tracks(te_track)
  
  # Create default session
  default_session_obj <- JBrowseR::default_session(
    assembly_obj,
    c(te_track)
  )
  
  # Return configuration components
  return(list(
    assembly = assembly_obj,
    tracks = tracks_obj,
    default_session = default_session_obj
  ))
}
