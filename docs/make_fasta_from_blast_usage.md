# make_fasta_from_blast Function Usage

## Overview

The `make_fasta_from_blast()` function automates extracting sequences from genomic BLAST alignments, extending consensus regions to include specified lengths of flanking sequence. This is based on the pipeline from the annaprotasio/TE_ManAnnot repository and implements the workflow described in the Goubert et al. manual TE curation methodology.

## Purpose

This function is useful for:
- Extracting extended TE copies from a genome for detailed manual inspection
- Generating multiple sequence alignments (MSAs) with flanking regions
- Curating TE consensus sequences with structural context

## Function Signature

```r
make_fasta_from_blast(
  genome,
  fasta_in,
  min_length = NULL,
  flank = 50,
  outdir = ".",
  cores = 1,
  modal = FALSE
)
```

## Parameters

- **genome**: Path to genome FASTA file
- **fasta_in**: Path to input FASTA consensus sequence(s) file
- **min_length**: Minimum alignment length threshold (default: NULL, which uses 90% query coverage)
- **flank**: Number of base pairs to extend on each side (default: 50)
- **outdir**: Output directory for results (default: current directory)
- **cores**: Number of CPU cores for BLAST (default: 1)
- **modal**: Whether to show modal spinner for UI integration (default: FALSE)

## Return Value

Returns the path to the output FASTA file containing extended sequences.

## Pipeline Steps

The function executes the following steps:

1. **Check/create BLAST database**: Ensures the genome has a BLAST database index
2. **Index genome**: Creates samtools faidx index if needed
3. **Run BLAST**: Executes BLAST with custom output format including query length
4. **Filter hits**: Filters by >90% query coverage (default) or minimum length
5. **Convert to BED**: Converts BLAST output to BED format
6. **Extend coordinates**: Extends BED regions by specified flank size on each side
7. **Extract sequences**: Uses bedtools getfasta to extract extended regions
8. **Clean up**: Removes intermediate files (BLAST output, BED files)

## Usage Examples

### Example 1: Extract TE copies with default settings

```r
# Load the function
source("R/make_fasta_from_blast.R")

# Extract TE copies with 50 bp flanking regions on each side
# Uses 90% query coverage filtering by default
result <- make_fasta_from_blast(
  genome = "genome.fasta",
  fasta_in = "te_consensus.fasta",
  flank = 50,
  outdir = "output",
  cores = 4
)

# Result contains the path to the extended FASTA file
print(result)
# [1] "output/te_consensus_extended.fasta"
```

### Example 2: Use minimum length filtering instead of coverage

```r
# Filter by minimum alignment length (500 bp) instead of coverage percentage
result <- make_fasta_from_blast(
  genome = "genome.fasta",
  fasta_in = "te_consensus.fasta",
  min_length = 500,
  flank = 100,
  outdir = "output",
  cores = 4
)
```

### Example 3: Larger flanking regions for detailed inspection

```r
# Extract with 200 bp flanking regions for detailed structural analysis
result <- make_fasta_from_blast(
  genome = "genome.fasta",
  fasta_in = "ltr_consensus.fasta",
  flank = 200,
  outdir = "ltr_analysis",
  cores = 8
)
```

## Requirements

The function requires the following tools to be installed and available in the TEammo conda environment:

- **BLAST+** (blastn, makeblastdb)
- **samtools** (for genome indexing)
- **bedtools** (for sequence extraction)

These are automatically available when using the TEammo conda environment.

## Output Files

The function generates:

- **{base_name}_extended.fasta**: Main output file with extended sequences
- Intermediate files are automatically cleaned up after successful execution

## Error Handling

The function includes comprehensive error handling:

- Validates input files exist
- Checks command execution status for all external tools
- Provides informative error messages with stderr output
- Checks for zero-length queries to avoid division by zero

## Performance Notes

- The function uses vectorized operations for BED coordinate extension
- BLAST parallelization can be controlled via the `cores` parameter
- For large genomes or libraries, consider using more cores

## Integration with TEammo App

When called from the TEammo Shiny app:

```r
# Set modal=TRUE to show progress spinners in the UI
result <- make_fasta_from_blast(
  genome = genome_path,
  fasta_in = consensus_path,
  flank = input$flank_size,
  outdir = session_outdir,
  cores = input$num_cores,
  modal = TRUE
)
```

## Related Documentation

- [MSA Curation vs Goubert](technical_notes/msa_curation_vs_goubert.md) - Technical background and motivation
- See also the TE-Aid and MCHelper documentation for complementary TE analysis workflows

## Notes

- The default 90% query coverage threshold is based on the Goubert et al. methodology
- BLAST database and genome index files are created only once and reused
- BED coordinates respect chromosome boundaries based on the genome index
- The function follows the same pattern as other TEammo R functions (e.g., `run_808080_pipeline.R`)
