#' Genome Upload UI Module
#'
#' @param id character. Shiny module id.
#'
#' @return UI elements for genome upload
genomeUploadUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    fluidRow(
      column(6,
             fileInput(
               ns("genomeFile"),
               "Genome file:",
               accept = c(".fna", ".fa", ".fasta", ".zip", ".gz")
             )
      ),
      column(6,
             textInput(
               ns("genomeSpecies"),
               "Species:",
               placeholder = "Enter species name"
             ),
             textInput(
               ns("genomeStrain"),
               "Strain:",
               placeholder = "Enter strain name"
             )
      )
    ),
    actionButton(ns("submitGenome"), "Upload genome"),
    verbatimTextOutput(ns("submitGenomeLog"), placeholder = TRUE)
  )
}


#' Genome upload Server module
#'
#' Handles genome upload, validation, logging and notifies when upload completes.
#'
#' @param id Shiny module id
#' @return reactive logical indicating successful upload
genomeUploadServer <- function(id) {
  moduleServer(id, function(input, output, session) {
    
    # Signal to notify successful upload
    upload_done <- reactiveVal(FALSE)
    
    observeEvent(input$submitGenome, {
      req(input$genomeSpecies != "")
      req(input$genomeStrain != "")
      req(input$genomeFile)
      # processGenomeUpload(strain = strain, species = species, shinyInput = input$genomeFile)
      output$submitGenomeLog <- renderText({
        processGenomeUpload(strain = input$genomeStrain, species = input$genomeSpecies, shinyInput = input$genomeFile)
      })
    }, ignoreInit = TRUE)
    
    return(upload_done)
  })
}
