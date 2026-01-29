
initFiles <- function() {
  list(teGenomes = list.files(path = "./data", pattern = "assembly_for_TEammo.fasta$", recursive = TRUE, full.names = TRUE)
       # Updated to use suffix-based matching for extensible raw library naming
       # Matches: RM2-families.fa, RM2-Heliano-families.fa, User-families.fa, etc.
       , teRm2Files = list.files("./data", pattern = "-families\\.fa$", recursive = TRUE, full.names = TRUE)
       , teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa")
                          , yes = "./data/db/allDatabases.clustered_rename.fa" #use the extended database
                          , no = "mchelper-ats/db/allDatabases.clustered_rename.fa" #if does not exist, use the included in MCHelper
       )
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
  # Toy library uses "RM2-Heliano" prefix to indicate it's a combined library
  file.copy("mchelper-ats/Test_dir/fasta_input/TE_lib_toy.fa", "data/dmel/toy/RM2_output/RM2-Heliano-families.fa")
  writeLines("Toy library included in MCHelper", con = "data/dmel/toy/RM2_output/toy-rmod.log")
}
