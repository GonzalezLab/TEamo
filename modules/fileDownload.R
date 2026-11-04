
fileDownloadUi <- function(id) {
  ns <- NS(id)
  
  uiOutput("teDownload")
  
}

fileDownloadServer <- function(id, species, strain) {
  moduleServer(id, function(input, output, session){
    ns <- session$ns
    
    output$teDownload <- 
      modalSpinner(
        title = "Preparing data to export..."
        , close = FALSE
      )
    
    # Prepare the tarball
    prepare_dataset_download(species = species, strain = strain, modal = TRUE)
  })
}