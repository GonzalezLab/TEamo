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


#' Get JBrowse2 Assembly Configuration
#'
#' Creates assembly configuration for JBrowse2R from a genome FASTA file.
#'
#' @param genome_file Path to the genome assembly FASTA file
#' @param assembly_name Name for the assembly (defaults to basename without extension)
#'
#' @return A list containing assembly configuration for JBrowse2R
#' @export
get_jbrowse_assembly_config <- function(genome_file, assembly_name = NULL) {
  
  if (!file.exists(genome_file)) {
    stop("Genome file does not exist: ", genome_file)
  }
  
  # Use basename without extension if name not provided
  if (is.null(assembly_name)) {
    assembly_name <- tools::file_path_sans_ext(basename(genome_file))
  }
  
  # Create assembly configuration
  assembly_config <- list(
    name = assembly_name,
    sequence = list(
      type = "ReferenceSequenceTrack",
      trackId = paste0(assembly_name, "_sequence"),
      adapter = list(
        type = "IndexedFastaAdapter",
        fastaLocation = list(
          uri = genome_file
        ),
        faiLocation = list(
          uri = paste0(genome_file, ".fai")
        )
      )
    )
  )
  
  return(assembly_config)
}


#' Get JBrowse2 GFF Track Configuration
#'
#' Creates track configuration for displaying GFF3 annotations in JBrowse2R.
#'
#' @param gff_file Path to the GFF3 annotation file
#' @param track_id Unique identifier for the track
#' @param track_name Display name for the track
#' @param track_category Category for organizing tracks (optional)
#'
#' @return A list containing track configuration for JBrowse2R
#' @export
get_jbrowse_gff_track <- function(gff_file, track_id, track_name, 
                                    track_category = "Annotation") {
  
  if (!file.exists(gff_file)) {
    stop("GFF file does not exist: ", gff_file)
  }
  
  # Create track configuration
  track_config <- list(
    type = "FeatureTrack",
    trackId = track_id,
    name = track_name,
    category = list(track_category),
    assemblyNames = list(),  # Will be set by assembly configuration
    adapter = list(
      type = "Gff3Adapter",
      gffLocation = list(
        uri = gff_file
      )
    )
  )
  
  return(track_config)
}


#' Initialize JBrowse2 Instance for Annotation Results
#'
#' Sets up a complete JBrowse2R instance with genome assembly and 
#' TE annotation tracks.
#'
#' @param genome_file Path to genome assembly FASTA file
#' @param gff_file Path to OneCodeToFindThemAll GFF output
#' @param assembly_name Name for the assembly (optional)
#'
#' @return A JBrowse2R configuration list ready for rendering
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
  
  # Create assembly configuration
  assembly_config <- get_jbrowse_assembly_config(genome_file, assembly_name)
  
  # Create TE annotation track
  te_track <- get_jbrowse_gff_track(
    gff_file = gff_file,
    track_id = "te_annotation",
    track_name = "TE Annotation (OneCodeToFindThemAll)",
    track_category = "TE Annotation"
  )
  
  # Update track assembly reference
  te_track$assemblyNames <- list(assembly_name)
  
  # Create JBrowse2 configuration
  jbrowse_config <- list(
    assembly = assembly_config,
    tracks = list(te_track),
    defaultSession = list(
      name = "TE Annotation Session",
      view = list(
        id = "linearGenomeView",
        type = "LinearGenomeView",
        tracks = list(
          list(
            type = "ReferenceSequenceTrack",
            configuration = paste0(assembly_name, "_sequence"),
            displays = list(
              list(
                type = "LinearReferenceSequenceDisplay",
                configuration = paste0(assembly_name, "_sequence-LinearReferenceSequenceDisplay")
              )
            )
          ),
          list(
            type = "FeatureTrack",
            configuration = "te_annotation",
            displays = list(
              list(
                type = "LinearBasicDisplay",
                configuration = "te_annotation-LinearBasicDisplay"
              )
            )
          )
        )
      )
    )
  )
  
  return(jbrowse_config)
}
