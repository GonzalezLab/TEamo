
fileDownloadUi <- function(id) {
  ns <- NS(id)
  
  tagList(
    uiOutput(ns("tePrepare"))
    , uiOutput(ns("downloadUI"))
  )
  
}

fileDownloadServer <- function(id, species, strain) {
  moduleServer(id, function(input, output, session){
    ns <- session$ns
    zipFile <- reactiveVal(NULL)
    output$tePrepare <-
      modalSpinner(
        title = "Preparing data to export..."
        , close = FALSE
      )
    
    # Prepare the tarball
    zipFile(prepare_dataset_download(species = species, strain = strain, modal = FALSE, only_curated_lib = TRUE))
    
    # Render download button once the ZIP is ready
    output$downloadUI <- showModal(modalDialog(
        title = "Data ready to export, click on the button"
        , footer = tagList(
          downloadButton(
            session$ns("download"),
            "Download ZIP"
          )
          , modalButton(label = "Close")
        )
        , easyClose = TRUE
      ))
    
    # Native Shiny download handler
    output$download <- downloadHandler(
      
      filename = function() {
        basename(zipFile())
      },
      
      content = function(file) {
        file.copy(zipFile(), file, overwrite = TRUE)
      },
      
      contentType = "application/zip"
    )
  })
}
