#' Parse a single path component
#'
#' Extract the path component at a given position from a path string.
#'
#' @param path Character scalar: a filesystem path.
#' @param position Integer scalar: 1-based index of the path part to return. Must be provided.
#'
#' @return Character scalar containing the requested path component.
#' @examples
#' parsePath("/a/b/c/d", 2)
#' @export
parsePath <- function(path, position = NULL) {
  if(is.null(position)) {
    stop("You must specify a position in the path")
  }
  parts <- fs::path_split(path) %>% unlist()
  parts[position]
}

#' Parse genome file paths into a tidy table
#'
#' Given a character vector of genome file paths, return a tibble with
#' columns identifying the original file path and the inferred Species,
#' Strain and Genome names based on their position in the path.
#'
#' The function assumes a directory layout where Species and Strain are
#' located relative to the end of the path (see implementation).
#'
#' @param paths Character vector of file paths.
#' @param original_paths Optional character vector of original genome file paths (before TEammo processing).
#'   If provided, these filenames will be shown in the Genome column instead of the TEammo standardized names.
#'
#' @return A tibble with columns:
#'   - Genome_file: original path (for internal use)
#'   - Species: inferred species (character)
#'   - Strain: inferred strain (character)
#'   - Genome: inferred genome filename (character) - original name if available
#'
#' @examples
#' parseGenomePaths(c("/data/speciesA/strain1/genome.fa"))
#' @export
parseGenomePaths <- function(paths, original_paths = NULL) {
  parts <- fs::path_split(paths)
  
  result <- tibble(
    Genome_file = paths,
    Species = vapply(parts, `[`, "", length(parts[[1]]) - 3),
    Strain  = vapply(parts, `[`, "", length(parts[[1]]) - 2)
    , Genome = vapply(parts, `[`, "", length(parts[[1]]))
  )
  
  # If original paths are provided, use their basenames for display
  if (!is.null(original_paths) && length(original_paths) > 0) {
    # Validate that lengths match
    if (length(original_paths) != length(paths)) {
      warning("Length mismatch between paths and original_paths. Original names will not be used.")
    } else {
      # Extract just the filename from original paths
      result$Genome <- basename(original_paths)
    }
  }
  
  result
}

#' Parse TE library file paths into a tidy table
#'
#' Given a character vector of RepeatMasker / TE library paths, return a tibble
#' with columns identifying the original path and the inferred Species, Strain
#' and Raw library filename.
#'
#' The function assumes a directory layout where Species and Strain are
#' located relative to the end of the path (see implementation).
#'
#' @param paths Character vector of file paths.
#'
#' @return A tibble with columns:
#'   - Raw_file: original path
#'   - Species: inferred species (character)
#'   - Strain: inferred strain (character)
#'   - Raw_lib: inferred raw library filename (character)
#'
#' @examples
#' parseTePaths(c("/data/speciesA/strain1/te_library.lib"))
#' @export
parseTePaths <- function(paths) {
  parts <- fs::path_split(paths)
  
  tibble(
    Raw_file = paths,
    Species = vapply(parts, `[`, "", length(parts[[1]]) - 3),
    Strain  = vapply(parts, `[`, "", length(parts[[1]]) - 2)
    , Raw_lib = vapply(parts, `[`, "", length(parts[[1]]))
  )
}

#' Build the master table linking genomes to TE libraries
#'
#' Construct a master table by matching genome files and TE library files on
#' Species and Strain. The input is expected to be a list-like object with
#' elements:
#'   - teGenomes: character vector of genome file paths (TEammo standardized)
#'   - teOriginalGenomes: character vector of original genome file paths (for display)
#'   - teRm2Files: character vector of TE library file paths
#'
#' Behaviour:
#'   - If no genomes are supplied, a one-row tibble with a Message and Status=0
#'     is returned.
#'   - If genomes exist but no TE libraries, the genomes are returned with
#'     Raw_lib = NA and Status = 0.
#'   - When both are present, the function left-joins genomes to TE files and
#'     computes a Status for each row using updateFileNames() and getMchStatus().
#'   - Original genome filenames are displayed when available.
#'
#' Note: updateFileNames() and getMchStatus() must be available in the calling
#' environment; they are used to compute the Status column.
#'
#' @param fileNames List (or named list-like) with elements teGenomes, teOriginalGenomes, and teRm2Files.
#'
#' @return A data.frame / tibble describing each genome and matched TE library,
#'   with a Status column (integer) indicating processing state.
#'
#' @examples
#' fileNames <- list(teGenomes = c("/data/speciesA/strain1/assembly_for_TEammo.fasta"),
#'                   teOriginalGenomes = c("/data/speciesA/strain1/genome.fa"),
#'                   teRm2Files = c("/data/speciesA/strain1/te.lib"))
#' buildMasterTable(fileNames)
#' @export
buildMasterTable <- function(fileNames) {
  
  genomeFiles <- fileNames$teGenomes
  originalFiles <- fileNames$teOriginalGenomes
  teFiles     <- fileNames$teRm2Files
  
  # --- No genomes → message table
  if (length(genomeFiles) == 0) {
    return(tibble(
      Message = "No genomes available. Please upload them from the Repeat finder section."
      , Status = 0
    ))
  }
  
  # Parse genome paths, using original filenames for display when available
  genome_tbl <- parseGenomePaths(genomeFiles, originalFiles)
  
  # --- No TE libraries yet (valid state)
  if (length(teFiles) == 0) {
    genome_tbl$Raw_lib <- NA_character_
    genome_tbl$Status  <- 0
    return(genome_tbl)
  }
  
  te_tbl <- parseTePaths(teFiles)
  
  master <- left_join(
    genome_tbl,
    te_tbl,
    by = c("Species", "Strain")
  ) %>% as.data.frame()
  
  master$Status <- lapply(1:nrow(master), function(i){
    fn <- list()
    fn <- updateFileNames(fn, master, i) 
    getMchStatus(fn) 
  }) %>% unlist()
  
  # Hide library name when repeat finder is still running (Status = 1)
  master$Raw_lib[master$Status == 1] <- NA_character_
  
  master
}

#' Refresh master table (wrapper)
#'
#' Convenience wrapper that rebuilds the master table from fileNames. Kept as a
#' separate function to support external callers that expect a `refresh` method.
#'
#' @param master Not used; kept for compatibility with callers that pass the current master.
#' @param fileNames List with teGenomes and teRm2Files (see buildMasterTable).
#'
#' @return The same value as buildMasterTable(fileNames).
#' @examples
#' refreshMasterTable(NULL, fileNames)
#' @export
refreshMasterTable <- function(master, fileNames) {
  buildMasterTable(fileNames)
}
