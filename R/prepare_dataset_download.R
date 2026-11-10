
prepare_dataset_download <- function (species, strain, modal = FALSE, only_curated_lib = FALSE) {
  inPath <- file.path("./data", species, strain)
  
  if (!dir.exists(inPath)) {
    stop("Directory does not exist: ", inPath)
  }
  # create downloads directory if not existing
  ensure_dir(file.path("./data/downloads"))
  
  if (only_curated_lib) {
    # create an export directory
    ensure_dir("export_TEamo")
    # copy raw library to the export directory
    patterns <- c(
      "-rawLib.fa$" # raw library
      , "curated_sequences_NR.fa$" # MCH automatic curated lib
      , "curated-TE-library.fa$" # manually curated lib
      , "-names-relation.tsv$" # name relations table
    )
    sapply(patterns, function(pattern){
      file <- list.files(inPath, pattern = pattern, recursive = TRUE, full.names = TRUE)
      file.copy(from = file, to = "export_TEamo/")
    })
    inFiles <- "export_TEamo"
  } else {
    inFiles <- inPath
  }
  outFile <- file.path(
    "data", "downloads"
    , paste0(
      "Curated-TE_",species, "_", strain, ".zip"
    )
  )
  
  if (file.exists(outFile) && !file.remove(outFile)) {
    stop("Unable to replace existing download archive: ", outFile)
  }
  
  zip_status <- utils::zip(
    zipfile = outFile,
    files = inFiles,
    flags = "-r"
  )
  if (!identical(zip_status, 0L) || !file.exists(outFile)) {
    stop("Failed to create ZIP archive: ", outFile)
  }
  
  # Close the modal once the tarball is created
  if(modal) removeModal()
  message("Zipfile created")
  unlink("export_TEamo", recursive = TRUE, force = TRUE)
  return(outFile)
}


# species <- "dev"
# strain <- "toy"
# prepare_dataset_download(species, strain, only_curated_lib = TRUE)
