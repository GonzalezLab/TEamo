
prepare_dataset_download <- function (species, strain, modal = FALSE) {
  inPath <- file.path("./data", species, strain)
  
  if (!dir.exists(inPath)) {
    stop("Directory does not exist: ", inPath)
  }
  # create downloads directory if not existing
  ensure_dir(file.path("./data/downloads"))
  
  outFile <- file.path(
    "data", "downloads"
    , paste0(
      "Curated-TE_",species, "_", strain, ".zip"
    )
  )
  
  zip_status <- utils::zip(
    zipfile = outFile,
    files = inPath,
    flags = "-r"
  )
  if (!identical(zip_status, 0L) || !file.exists(outFile)) {
    stop("Failed to create ZIP archive: ", outFile)
  }
  
  # Close the modal once the tarball is created
  if(modal) removeModal()
  message("Zipfile created")
  return(outFile)
}


# species <- "dev"
# strain <- "toy"
# prepare_dataset_download(species, strain)
