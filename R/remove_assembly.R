
remove_assembly <- function(fileNames){
  if(length(fileNames) <= 3) {
    warning("You must select species and strain first")
    invisible(FALSE)
  }
  c(
    dirname(fileNames$teGenome)
    , dirname(fileNames$teRepeatLib)
    , dirname(fileNames$teCleanLib)
  ) %>%
    unlink(recursive = TRUE)
  # Trigger table refresh if reactiveVal provided
  fileNames$refresh <- Sys.time()  # simple reactive trigger
}

initFiles <- function() {
  list(teGenomes = list.files(path = "./data/0_raw", pattern = "assembly_for_TEammo.fasta$", recursive = TRUE, full.names = TRUE)
       , teRm2Files = list.files("./data/RM2_output", pattern = "RM2-Heliano-families.fa$", recursive = TRUE, full.names = TRUE)
       , teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa")
                          , yes = "./data/db/allDatabases.clustered_rename.fa" #use the growed database
                          , no = "mchelper-ats/db/allDatabases.clustered_rename.fa" #if does not exist, use the included in MCHelper
       )
  )
}
