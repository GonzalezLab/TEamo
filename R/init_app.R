

if(dir.exists("./data")) {
  message("Existing data directory, skip initialization")
} else {
  dir.create("./data")
  message("Initiating an empty app...")
  
  clean_genome_for_teammo <- function(
    genomeFile
    , dirDest
  ){
    system(paste0("sed -E '/^>/ s/([^>A-Za-z0-9_-])/_/g' ", genomeFile, " > ", dirDest, "/assembly_for_TEammo.fasta"))
    message("Genome assembly cleaned")
  }
  
  unzip("mchelper-ats/Test_dir/fasta_input/Dmel_genome.zip", exdir = "data/0_raw/dmel/toy")
  clean_genome_for_teammo("data/0_raw/dmel/toy/Dmel_genome.fna", "data/0_raw/dmel/toy/")
  
  
  dir.create("data/RM2_output/dmel/toy", recursive = TRUE)
  file.copy("mchelper-ats/Test_dir/fasta_input/TE_lib_toy.fa", "data/RM2_output/dmel/toy/RM2-Heliano-families.fa")
  
}
