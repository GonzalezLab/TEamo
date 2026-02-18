#' Extract Extended Flanking Regions from BLAST Results
#'
#' This function automates extracting sequences from genomic BLAST alignments,
#' extending consensus regions to include specified lengths of flanking sequence.
#' Based on the pipeline from annaprotasio/TE_ManAnnot repository.
#'
#' @param genome Path to genome FASTA file
#' @param fasta_in Path to input FASTA consensus sequence(s) file
#' @param min_length Minimum alignment length threshold (default: NULL, uses 90% query coverage)
#' @param flank Number of base pairs to extend on each side (default: 50)
#' @param outdir Output directory for results (default: current directory)
#' @param cores Number of CPU cores for BLAST (default: 1)
#' @param modal Whether to show modal spinner (default: FALSE)
#'
#' @return Path to output FASTA file with extended sequences
#' @export
extend_consensus <- function(genome, fasta_in, min_perc_length = 90,
                             flank = 50, outdir = ".", cores = 1
                             , logFile = NULL
                             , modal = FALSE) {
  require(dplyr)
  # Validate inputs
  if (!file.exists(genome)) {
    stop("Genome file does not exist: ", genome)
  }
  
  if (!file.exists(fasta_in)) {
    stop("Input FASTA file does not exist: ", fasta_in)
  }
  
  if (flank < 0) {
    stop("Flank size must be non-negative")
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  
  # Step 3: Run original make_fasta_from_blast for each consensus
  
  teLib <- Biostrings::readDNAStringSet(fasta_in)
  BiocParallel::bplapply(names(teLib), function(seqId) {
    # seqId <- names(teLib)[1] # debug
    seqName <- seqId %>% gsub(pattern = "#.*", replacement = "", .)
    seqLength <- Biostrings::width(teLib[seqId])
    seqPath <- file.path(outdir, paste0(seqName, ".fasta"))
    extPath <- file.path(outdir, paste0(seqName, ".fasta.blast.bed.fa"))
    alnPath <- file.path(outdir, paste0(seqName, ".aln.fa"))
    Biostrings::writeXStringSet(teLib[seqId], filepath = seqPath)
    min_length <- round(seqLength * min_perc_length/100)
    system2(
      "conda"
      , args = c(
        "run -n TEammo --no-capture-output"
        , "bash"
        , "scripts/make_fasta_from_blast.sh", genome, seqPath
        , min_length
        , flank
        , outdir
      )
    )
    # run MAFFT
    system2(
      "conda"
      , args = c(
        "run -n TEammo --no-capture-output"
        , "mafft"
        , extPath
      )
      , stdout = alnPath
      # , stderr = 
    )
  }
  ,BPPARAM = BiocParallel::MulticoreParam(cores))
  
  # Remove files not related to alignment
  files2Remove <- list.files(outdir, recursive = TRUE, full.names = TRUE) %>%
    grep(pattern = ".aln.fa$", value = TRUE, invert = TRUE)
  unlink(files2Remove)
  
  if (!is.null(logFile)) {
    write(x = "Consensus were extended sucessfully!", file = logFile, append = TRUE)
  }
}

