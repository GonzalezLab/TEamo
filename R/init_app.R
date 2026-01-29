
initFiles <- function() {
  # Find TEammo-standardized genome files (used internally)
  teammo_genomes <- list.files(path = "./data", pattern = "assembly_for_TEammo.fasta$", recursive = TRUE, full.names = TRUE)
  
  # Find original genome files (for display) - any fasta file that's not the TEammo version
  # Look in the same 0_raw directories
  original_genomes <- character(0)
  if (length(teammo_genomes) > 0) {
    genome_dirs <- dirname(teammo_genomes)
    original_genomes <- unlist(lapply(genome_dirs, function(dir) {
      files <- list.files(dir, pattern = "\\.(fna|fa|fasta)(\\.gz)?$", full.names = TRUE)
      # Exclude the TEammo file itself
      files <- files[!grepl("assembly_for_TEammo", files)]
      # Return the first non-TEammo file found, or empty string
      if (length(files) > 0) files[1] else ""
    }))
  }
  
  list(
    teGenomes = teammo_genomes,
    teOriginalGenomes = original_genomes[original_genomes != ""],
    # Updated to use suffix-based matching for extensible raw library naming
    # Matches: RM2-rawLib.fa, RM2-Heliano-rawLib.fa, User-rawLib.fa, etc.
    # This excludes intermediate RM2 output files like {strain}-families.fa
    teRm2Files = list.files("./data", pattern = "-rawLib\\.fa$", recursive = TRUE, full.names = TRUE),
    teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa"),
                     yes = "./data/db/allDatabases.clustered_rename.fa",
                     no = "mchelper-ats/db/allDatabases.clustered_rename.fa")
  )
}

clean_genome_for_teammo <- function(
    genomeFile
    , dirDest
){
  system(paste0("sed -E '/^>/ s/([^>A-Za-z0-9_-])/_/g' ", genomeFile, " > ", dirDest, "/assembly_for_TEammo.fasta"))
  message("Genome assembly cleaned")
}

if(dir.exists("./data")) {
  message("Existing data directory, skip initialization")
} else {
  dir.create("./data")
  message("Initiating an empty app...")
  
  
  unzip("mchelper-ats/Test_dir/fasta_input/Dmel_genome.zip", exdir = "data/dmel/toy/0_raw")
  clean_genome_for_teammo("data/dmel/toy/0_raw/Dmel_genome.fna", "data/dmel/toy/0_raw")
  
  dir.create("data/dmel/toy/RM2_output", recursive = TRUE)
  # Toy library uses "RM2-Heliano" prefix with -rawLib.fa suffix
  file.copy("mchelper-ats/Test_dir/fasta_input/TE_lib_toy.fa", "data/dmel/toy/RM2_output/RM2-Heliano-rawLib.fa")
  writeLines("Toy library included in MCHelper", con = "data/dmel/toy/RM2_output/toy-rmod.log")
}
