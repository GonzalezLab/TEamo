# R/master_table.R --------------------------------------------------------

library(dplyr)
library(tibble)
library(fs)
library(stringr)

# ---- Helpers ------------------------------------------------------------

parsePath <- function(path, position = NULL) {
  if(is.null(position)) {
    stop("You must specify a position in the path")
  }
  parts <- fs::path_split(path) %>% unlist()
  parts[position]
}

parseGenomePaths <- function(paths) {
  parts <- fs::path_split(paths)
  
  tibble(
    Genome_file = paths,
    Species = vapply(parts, `[`, "", length(parts[[1]]) - 3),
    Strain  = vapply(parts, `[`, "", length(parts[[1]]) - 2)
    , Genome = vapply(parts, `[`, "", length(parts[[1]]))
  )
}

parseTePaths <- function(paths) {
  parts <- fs::path_split(paths)
  
  tibble(
    Raw_file = paths,
    Species = vapply(parts, `[`, "", length(parts[[1]]) - 3),
    Strain  = vapply(parts, `[`, "", length(parts[[1]]) - 2)
    , Raw_lib = vapply(parts, `[`, "", length(parts[[1]]))
  )
}

# ---- Master table builder -----------------------------------------------

buildMasterTable <- function(fileNames) {
  
  genomeFiles <- fileNames$teGenomes
  teFiles     <- fileNames$teRm2Files
  
  # --- No genomes → message table
  if (length(genomeFiles) == 0) {
    return(tibble(
      Message = "No genomes available. Please upload them from the RepeatModelling section and run repeat modeller."
      , Status = 0
    ))
  }
  
  genome_tbl <- parseGenomePaths(genomeFiles)
  
  # --- No TE libraries yet (valid state)
  if (length(teFiles) == 0) {
    genome_tbl$Raw_lib <- NA_character_
    genome_tbl$Status  <- -1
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
  
  master
}

# ---- Incremental update -------------------------------------------------

refreshMasterTable <- function(master, fileNames) {
  buildMasterTable(fileNames)
}
