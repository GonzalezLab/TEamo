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
make_fasta_from_blast <- function(genome, fasta_in, min_length = NULL, 
                                   flank = 50, outdir = ".", cores = 1, 
                                   modal = FALSE) {
  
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
  
  message("=== make_fasta_from_blast pipeline ===")
  message("Genome: ", genome)
  message("Input FASTA: ", fasta_in)
  message("Min length: ", ifelse(is.null(min_length), "90% query coverage", min_length))
  message("Flank size: ", flank, " bp")
  message("Output directory: ", outdir)
  
  # Generate output file names
  base_name <- tools::file_path_sans_ext(basename(fasta_in))
  blast_out <- file.path(outdir, paste0(base_name, ".blast"))
  bed_file <- file.path(outdir, paste0(base_name, ".bed"))
  extended_bed <- file.path(outdir, paste0(base_name, "_extended.bed"))
  genome_index <- paste0(genome, ".fai")
  output_fasta <- file.path(outdir, paste0(base_name, "_extended.fasta"))
  
  # Step 1: Check/create BLAST database
  blast_db_check(genome, modal)
  
  # Step 2: Index genome with samtools if needed
  samtools_index_check(genome, genome_index, modal)
  
  # Step 3: Run BLAST
  run_blast_for_extraction(
    query = fasta_in,
    db = genome,
    cores = cores,
    outfile = blast_out,
    modal = modal
  )
  
  # Step 4: Convert BLAST to BED and filter by coverage/length
  blast_to_bed(
    blast_file = blast_out,
    bed_file = bed_file,
    fasta_in = fasta_in,
    min_length = min_length
  )
  
  # Step 5: Extend BED coordinates
  extend_bed_regions(
    bed_file = bed_file,
    extended_bed = extended_bed,
    genome_index = genome_index,
    flank = flank
  )
  
  # Step 6: Extract sequences using bedtools
  extract_sequences(
    genome = genome,
    bed_file = extended_bed,
    output_fasta = output_fasta,
    modal = modal
  )
  
  # Step 7: Clean up intermediate files
  cleanup_intermediate_files(blast_out, bed_file, extended_bed)
  
  message("=== Pipeline completed successfully ===")
  message("Output file: ", output_fasta)
  
  return(output_fasta)
}


#' Check and create BLAST database if needed
#' @keywords internal
blast_db_check <- function(genome, modal = FALSE) {
  # Check if BLAST database files exist
  db_files <- paste0(genome, c(".nhr", ".nin", ".nsq"))
  
  if (all(file.exists(db_files))) {
    message("BLAST database already exists, skipping creation")
    return(invisible(TRUE))
  }
  
  message("Creating BLAST database...")
  
  if (modal) {
    modalSpinner(
      title = "Creating BLAST database",
      text = "Please wait",
      close = FALSE
    )
  }
  
  result <- system2(
    "conda",
    args = c(
      "run", "-n", "TEammo", "--no-capture-output",
      "makeblastdb",
      "-in", genome,
      "-dbtype", "nucl"
    ),
    stdout = TRUE,
    stderr = TRUE
  )
  
  if (modal) removeModal()
  
  # Check if command succeeded
  if (!is.null(attr(result, "status")) && attr(result, "status") != 0) {
    stop("makeblastdb failed with exit code ", attr(result, "status"), 
         ". Error: ", paste(result, collapse = "\n"))
  }
  
  # Check if database was created successfully
  if (!all(file.exists(db_files))) {
    stop("Failed to create BLAST database")
  }
  
  message("BLAST database created successfully")
  invisible(TRUE)
}


#' Check and create samtools index if needed
#' @keywords internal
samtools_index_check <- function(genome, genome_index, modal = FALSE) {
  if (file.exists(genome_index)) {
    message("Genome index already exists, skipping creation")
    return(invisible(TRUE))
  }
  
  message("Creating genome index with samtools...")
  
  if (modal) {
    modalSpinner(
      title = "Indexing genome",
      text = "Please wait",
      close = FALSE
    )
  }
  
  result <- system2(
    "conda",
    args = c(
      "run", "-n", "TEammo", "--no-capture-output",
      "samtools", "faidx", genome
    ),
    stdout = TRUE,
    stderr = TRUE
  )
  
  if (modal) removeModal()
  
  # Check if command succeeded
  if (!is.null(attr(result, "status")) && attr(result, "status") != 0) {
    stop("samtools faidx failed with exit code ", attr(result, "status"), 
         ". Error: ", paste(result, collapse = "\n"))
  }
  
  if (!file.exists(genome_index)) {
    stop("Failed to create genome index")
  }
  
  message("Genome index created successfully")
  invisible(TRUE)
}


#' Run BLAST for sequence extraction
#' @keywords internal
run_blast_for_extraction <- function(query, db, cores, outfile, modal = FALSE) {
  if (file.exists(outfile)) {
    message("BLAST output already exists, skipping BLAST step")
    return(invisible(TRUE))
  }
  
  message("Running BLAST...")
  
  if (modal) {
    modalSpinner(
      title = "Running BLAST",
      text = "Please wait",
      close = FALSE
    )
  }
  
  # BLAST with tabular output format
  # Format: qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore qlen slen
  result <- system2(
    "conda",
    args = c(
      "run", "-n", "TEammo", "--no-capture-output",
      "blastn",
      "-query", query,
      "-db", db,
      "-num_threads", cores,
      "-outfmt", "6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore qlen slen",
      "-out", outfile
    ),
    stdout = TRUE,
    stderr = TRUE
  )
  
  if (modal) removeModal()
  
  # Check if command succeeded
  if (!is.null(attr(result, "status")) && attr(result, "status") != 0) {
    stop("blastn failed with exit code ", attr(result, "status"), 
         ". Error: ", paste(result, collapse = "\n"))
  }
  
  if (!file.exists(outfile) || file.info(outfile)$size == 0) {
    stop("BLAST failed or produced no results")
  }
  
  message("BLAST completed successfully")
  invisible(TRUE)
}


#' Convert BLAST output to BED format with filtering
#' @keywords internal
blast_to_bed <- function(blast_file, bed_file, fasta_in, min_length = NULL) {
  message("Converting BLAST to BED and filtering...")
  
  # Read BLAST output
  blast_data <- read.table(
    blast_file,
    header = FALSE,
    stringsAsFactors = FALSE,
    col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", 
                  "gapopen", "qstart", "qend", "sstart", "send", 
                  "evalue", "bitscore", "qlen", "slen")
  )
  
  if (nrow(blast_data) == 0) {
    stop("No BLAST hits found")
  }
  
  # Calculate query coverage
  # Note: qstart can be > qend for minus strand alignments, so we use abs()
  # Check for zero-length queries to avoid division by zero
  if (any(blast_data$qlen == 0)) {
    stop("BLAST results contain zero-length queries")
  }
  blast_data$qcov <- (abs(blast_data$qend - blast_data$qstart) + 1) / blast_data$qlen
  
  # Filter by coverage (>90%) or minimum length
  if (is.null(min_length)) {
    # Filter by 90% query coverage
    filtered_data <- blast_data[blast_data$qcov > 0.9, ]
    message("Filtered hits by >90% query coverage: ", nrow(filtered_data), " hits")
  } else {
    # Filter by minimum length
    filtered_data <- blast_data[blast_data$length >= min_length, ]
    message("Filtered hits by minimum length (", min_length, " bp): ", nrow(filtered_data), " hits")
  }
  
  if (nrow(filtered_data) == 0) {
    stop("No hits passed the filtering criteria")
  }
  
  # Convert to BED format
  # BED format: chr start end name score strand
  bed_data <- data.frame(
    chr = filtered_data$sseqid,
    start = pmin(filtered_data$sstart, filtered_data$send) - 1, # BED is 0-based
    end = pmax(filtered_data$sstart, filtered_data$send),
    name = paste0(filtered_data$qseqid, "_", seq_len(nrow(filtered_data))),
    score = filtered_data$bitscore,
    strand = ifelse(filtered_data$sstart < filtered_data$send, "+", "-")
  )
  
  # Write BED file
  write.table(
    bed_data,
    file = bed_file,
    quote = FALSE,
    sep = "\t",
    row.names = FALSE,
    col.names = FALSE
  )
  
  message("BED file created with ", nrow(bed_data), " regions")
  invisible(TRUE)
}


#' Extend BED regions by flank size
#' @keywords internal
extend_bed_regions <- function(bed_file, extended_bed, genome_index, flank) {
  message("Extending BED coordinates by ", flank, " bp...")
  
  # Read BED file
  bed_data <- read.table(bed_file, header = FALSE, stringsAsFactors = FALSE)
  
  # Read genome index to get chromosome sizes
  genome_sizes <- read.table(
    genome_index,
    header = FALSE,
    stringsAsFactors = FALSE,
    col.names = c("chr", "length", "offset", "linebases", "linewidth")
  )
  
  # Create a lookup for chromosome sizes
  chr_sizes <- setNames(genome_sizes$length, genome_sizes$chr)
  
  # Extend coordinates
  extended_data <- bed_data
  extended_data[, 2] <- pmax(0, bed_data[, 2] - flank)  # start (0-based, can't be negative)
  
  # End can't exceed chromosome length - vectorized approach
  extended_end <- bed_data[, 3] + flank
  # Look up chromosome sizes for each entry
  chr_max <- chr_sizes[as.character(extended_data[, 1])]
  # Use chromosome size limit where available, otherwise use extended_end
  extended_data[, 3] <- ifelse(!is.na(chr_max), pmin(extended_end, chr_max), extended_end)
  
  # Write extended BED file
  write.table(
    extended_data,
    file = extended_bed,
    quote = FALSE,
    sep = "\t",
    row.names = FALSE,
    col.names = FALSE
  )
  
  message("Extended BED file created")
  invisible(TRUE)
}


#' Extract sequences using bedtools getfasta
#' @keywords internal
extract_sequences <- function(genome, bed_file, output_fasta, modal = FALSE) {
  message("Extracting sequences with bedtools...")
  
  if (modal) {
    modalSpinner(
      title = "Extracting sequences",
      text = "Please wait",
      close = FALSE
    )
  }
  
  result <- system2(
    "conda",
    args = c(
      "run", "-n", "TEammo", "--no-capture-output",
      "bedtools", "getfasta",
      "-fi", genome,
      "-bed", bed_file,
      "-fo", output_fasta,
      "-name"
    ),
    stdout = TRUE,
    stderr = TRUE
  )
  
  if (modal) removeModal()
  
  # Check if command succeeded
  if (!is.null(attr(result, "status")) && attr(result, "status") != 0) {
    stop("bedtools getfasta failed with exit code ", attr(result, "status"), 
         ". Error: ", paste(result, collapse = "\n"))
  }
  
  if (!file.exists(output_fasta)) {
    stop("Failed to extract sequences with bedtools")
  }
  
  message("Sequences extracted successfully")
  invisible(TRUE)
}


#' Clean up intermediate files
#' @keywords internal
cleanup_intermediate_files <- function(...) {
  files <- list(...)
  message("Cleaning up intermediate files...")
  
  for (file in files) {
    if (file.exists(file)) {
      file.remove(file)
      message("Removed: ", file)
    }
  }
  
  invisible(TRUE)
}
