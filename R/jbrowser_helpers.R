#' Check if Annotation Pipeline has been Run
#'
#' Verifies that both RepeatMasker and OneCodeToFindThemAll have completed
#' successfully by checking for required output files.
#'
#' @param annotation_dir Path to the annotation output directory
#'
#' @return A list with 'complete' (logical), 'message' (character), and 
#'   'missing_files' (character vector) indicating which files are missing
#' @export
check_annotation_complete <- function(annotation_dir) {
  
  # Check if annotation directory exists
  if (is.null(annotation_dir) || !dir.exists(annotation_dir)) {
    return(list(
      complete = FALSE,
      message = "Annotation directory does not exist. Please run the annotation pipeline first.",
      missing_files = c("annotation_dir")
    ))
  }
  
  # Required output files from annotation pipeline
  required_files <- c(
    repeatmasker_out = "repeatmasker.out",
    onecode_gff = "onecode.gff"
  )
  
  # Check for each required file
  missing_files <- character()
  for (file_name in required_files) {
    file_path <- file.path(annotation_dir, file_name)
    if (!file.exists(file_path)) {
      missing_files <- c(missing_files, file_name)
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
        "Annotation incomplete. Missing files:",
        paste(missing_files, collapse = ", ")
      ),
      missing_files = missing_files
    ))
  }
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
  
  # Check if genome file is bgzipped
  is_bgzipped <- grepl("\\.gz$", genome_file, ignore.case = TRUE)
  
  # Create assembly using JBrowseR's assembly() function
  assembly_obj <- JBrowseR::assembly(
    genome_file,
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
  
  # Create track using JBrowseR's track_feature() function
  track_obj <- JBrowseR::track_feature(
    gff_file,
    assembly_obj,
    track_id = track_id,
    name = track_name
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
