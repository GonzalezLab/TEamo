#' Extract Extended Flanking Regions from BLAST Results
#'
#' This function automates extracting sequences from genomic BLAST alignments,
#' extending consensus regions to include specified lengths of flanking sequence.
#' Based on the pipeline from annaprotasio/TE_ManAnnot repository.
#'
#' @param genome Path to genome FASTA file
#' @param fasta_in Path to input FASTA consensus sequence(s) file
#' @param min_perc_length Minimum alignment length as percentage of query (default: 90)
#' @param flank Number of base pairs to extend on each side (default: 50)
#' @param outdir Output directory for results (default: current directory)
#' @param cores Number of CPU cores for parallel processing (default: 1)
#' @param logFile Optional path to log file for completion message (default: NULL)
#'
#' @return NULL (invisibly). Creates alignment files in outdir as side effect.
#' @export
extend_consensus <- function(genome, fasta_in, min_perc_length = 90,
                             flank = 50, outdir = ".", cores = 1
                             , logFile = NULL) {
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
  
  if (min_perc_length < 0 || min_perc_length > 100) {
    stop("min_perc_length must be between 0 and 100 (percentage of query length)")
  }
  
  # Require outdir to be a dedicated directory (not the current working directory)
  # to prevent the cleanup step from accidentally deleting unrelated files.
  if (normalizePath(outdir, mustWork = FALSE) == normalizePath(".")) {
    stop("outdir must not be the current working directory. Please provide a dedicated output directory.")
  }
  
  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE)
  }
  
  # Step 3: Run original make_fasta_from_blast for each consensus
  
  teLib <- Biostrings::readDNAStringSet(fasta_in)
  BiocParallel::bplapply(names(teLib), function(seqId) {
    # seqId <- names(teLib)[1] # debug
    seqName <- gsub(pattern = "#.*", replacement = "", x = seqId)
    
    # SECURITY: Sanitize seqName to prevent command injection
    # Only allow alphanumeric, underscore, hyphen, and period
    seqName <- gsub("[^A-Za-z0-9._-]", "_", seqName)
    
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
    # add consensus sequence to multiple alignment
    tmpPath <- file.path(outdir, paste0(seqName, "_tmp.fa"))
    # Concatenate seqPath and extPath into tmpPath using base R
    file.copy(seqPath, tmpPath, overwrite = TRUE)
    file.append(tmpPath, extPath)
    # run MAFFT
    system2(
      "conda"
      , args = c(
        "run -n TEammo --no-capture-output"
        , "mafft"
        , tmpPath
      )
      , stdout = alnPath
      # , stderr = 
    )
  }
  ,BPPARAM = BiocParallel::MulticoreParam(cores))
  
  # Remove intermediate files created by this pipeline in the output directory.
  # Note: BLAST database index files (.nin, .nhr, .nsq) are created next to the
  # genome file (not in outdir) and are therefore not removed here.
  # Only remove files with specific extensions to avoid deleting unrelated files.
  intermediate_extensions <- c(
    ".fasta$", ".fasta.blast.bed$", ".fasta.blast.flank.bed$",
    ".fasta.blast.bed.fa$", "_tmp.fa$"
  )
  files2Remove <- list.files(outdir, recursive = TRUE, full.names = TRUE)
  files2Remove <- files2Remove[grepl(paste(intermediate_extensions, collapse = "|"), files2Remove)]
  # Extra safety: ensure we're not deleting alignment files
  files2Remove <- files2Remove[!grepl(".aln.fa$", files2Remove)]
  unlink(files2Remove)
  
  if (!is.null(logFile)) {
    write(x = "Consensus were extended successfully!", file = logFile, append = TRUE)
  }
  
  invisible(NULL)
}

