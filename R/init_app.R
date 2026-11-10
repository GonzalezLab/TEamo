
#' Discover genome assemblies, raw TE libraries, and the active BLAST database
#'
#' Scans the \code{./data} directory for TEamo-standardised genome files and
#' raw TE libraries, and selects the appropriate BLAST reference database for
#' MCHelper.
#'
#' @return A named list with:
#' \describe{
#'   \item{\code{teGenomes}}{Character vector of paths to
#'     \code{assembly_for_TEamo.fasta} files.}
#'   \item{\code{teOriginalGenomes}}{Character vector of paths to the
#'     corresponding original genome files (for display).}
#'   \item{\code{teRm2Files}}{Character vector of paths to raw TE library
#'     files matching the \code{*-rawLib.fa} suffix pattern.}
#'   \item{\code{teMchDb}}{Path to the active BLAST reference database.
#'     Prefers the extended user database in \code{data/db/}; falls back to
#'     the bundled MCHelper database.}
#' }
#'
#' @examples
#' \dontrun{
#' files <- initFiles()
#' }
initFiles <- function(dev_mode = FALSE) {
  # Find TEamo-standardized genome files (used internally)
  teammo_genomes <- list.files(path = "./data", pattern = "assembly_for_TEamo.fasta$", recursive = TRUE, full.names = TRUE)
  
  # Find original genome files (for display) - any fasta file that's not the TEamo version
  # Look in the same 0_raw directories
  original_genomes <- character(0)
  if (length(teammo_genomes) > 0) {
    genome_dirs <- dirname(teammo_genomes)
    original_genomes <- unlist(lapply(genome_dirs, function(dir) {
      files <- list.files(dir, pattern = "\\.(fna|fa|fasta)(\\.gz)?$", full.names = TRUE)
      # Exclude the TEamo file itself
      files <- files[!grepl("assembly_for_TEamo", files)]
      # Return the first non-TEamo file found, or empty string
      if (length(files) > 0) files[1] else ""
    }))
  }
  
  if(dir.exists("./data")) {
    message("Existing data directory, skip initialization")
  } else {
    dir.create("./data")
    message("Initiating an empty app...\n\n")
  }
  
  if (dev_mode){
    message("\n\n ⚠️ dev mode enabled ⚠️\n\n")
    # Prepare a dummy genome for app testing/developing
    dev_genome <- "data/dev/dev/0_raw/assembly_for_TEamo.fasta"
    if(!file.exists(dev_genome)) {
      cat("Preparing dummy genome....\n")
      dir.create("data/dev/dev/0_raw", recursive = TRUE)
      cleanFasta("N2_subset3.fna.gz", outfile = dev_genome)
      message("Dummy genome created")
    } else {
      message("Existing dummy genome:", dev_genome)
    }
    
    # Prepare a Toy library from MCHelper
    dev_genome <- "data/dev/toy/0_raw/assembly_for_TEamo.fasta"
    if(!file.exists(dev_genome)) {
      cat("Preparing toy library....\n\n")
      unzip("MCHelper/Test_dir/fasta_input/Dmel_genome.zip", exdir = "data/dev/toy/0_raw")
      cleanFasta("data/dev/toy/0_raw/Dmel_genome.fna", outfile = "data/dev/toy/0_raw/assembly_for_TEamo.fasta")
      
      dir.create("data/dev/toy/RM2_output", recursive = TRUE)
      # Toy library uses "RM2-Heliano" prefix with -rawLib.fa suffix
      file.copy("MCHelper/Test_dir/fasta_input/TE_lib_toy.fa", "data/dev/toy/RM2_output/RM2-Heliano-rawLib.fa")
      writeLines("Toy library included in MCHelper", con = "data/dev/toy/RM2_output/dev_toy-rmod.log")
      message("Toy library created")
    } else {
      message("Existing toy genome:", dev_genome)
    }
  }
  teammo_genomes <- list.files(path = "./data", pattern = "assembly_for_TEamo.fasta$", recursive = TRUE, full.names = TRUE)
  list(
    teGenomes = teammo_genomes,
    teOriginalGenomes = original_genomes[original_genomes != ""],
    # Updated to use suffix-based matching for extensible raw library naming
    # Matches: RM2-rawLib.fa, RM2-Heliano-rawLib.fa, User-rawLib.fa, etc.
    # This excludes intermediate RM2 output files like {strain}-families.fa
    teRm2Files = list.files("./data", pattern = "-rawLib\\.fa$", recursive = TRUE, full.names = TRUE),
    teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa"),
                     yes = "./data/db/allDatabases.clustered_rename.fa",
                     no = "MCHelper/db/allDatabases.clustered_rename.fa")
  )
}

#' Clean a genome assembly FASTA for TEamo compatibility
#'
#' Runs a \code{sed} command to replace any non-standard characters in
#' sequence header lines with underscores, writing the cleaned assembly to
#' \code{<dirDest>/assembly_for_TEamo.fasta}. This ensures compatibility with
#' downstream tools such as RepeatMasker (which restricts identifier
#' characters).
#'
#' @param genomeFile Character string. Path to the input genome FASTA file.
#' @param dirDest Character string. Destination directory for the cleaned
#'   file.
#'
#' @return Called for its side effects. Prints a message on completion.
#'
#' @seealso \code{\link{cleanFasta}}
clean_genome_for_teammo <- function(
    genomeFile
    , dirDest
){
  system(paste0("sed -E '/^>/ s/([^>A-Za-z0-9_-])/_/g' ", genomeFile, " > ", dirDest, "/assembly_for_TEamo.fasta"))
  message("Genome assembly cleaned")
}
