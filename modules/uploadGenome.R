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

processGenomeUpload <- function(species, strain, shinyInput){
  genomeDir <- paste("./data/0_raw", species, strain, sep = "/")
  if(dir.exists(genomeDir)){
    showModal(modalDialog(title = "Genome directory already exists, please check species and strain"))
  } else{
    dir.create(genomeDir, recursive = TRUE)
    genomeSrc <- shinyInput$datapath # Path temporal del archivo subido
    genomeDest <- file.path(genomeDir, shinyInput$name) # Nuevo path con el nombre original
    file.copy(genomeSrc, genomeDest) # Copiar el archivo al destino
    file.remove(genomeSrc)
    if(tools::file_ext(genomeDest) == "zip") {
      unzip(genomeDest, exdir = genomeDir)
      file.remove(genomeDest)
    }
    if(tools::file_ext(genomeDest) == "gz") {
      system(paste0("gunzip ", genomeDest))
    }
    paste0("Genome file uploaded ", genomeSrc, " and moved to ", genomeDest)
  }
}

#' Genome Upload Server Module
#'
#' @param id character. Shiny module id.
#' @param fileNames reactiveVal or reactiveValues. Optional, a reactive object to trigger table refresh after upload.
#'
#' @return None, handles genome upload and logs
genomeUploadServer <- function(id, fileNames = NULL) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    observeEvent(input$submitGenome, {
      # Initialize log
      log_text <- NULL
      
      # Validate Species
      if (is.null(input$genomeSpecies) || input$genomeSpecies == "") {
        log_text <- "Error: Species name is required."
        output$submitGenomeLog <- renderText(log_text)
        return()
      }
      
      # Validate Strain
      if (is.null(input$genomeStrain) || input$genomeStrain == "") {
        log_text <- "Error: Strain name is required."
        output$submitGenomeLog <- renderText(log_text)
        return()
      }
      
      # Replace bad characters (spaces, special chars) with underscores
      species_clean <- gsub("[^A-Za-z0-9_]", "_", input$genomeSpecies)
      strain_clean <- gsub("[^A-Za-z0-9_]", "_", input$genomeStrain)
      if (species_clean != input$genomeSpecies || strain_clean != input$genomeStrain) {
        log_text <- paste0(
          "Warning: Invalid characters in species or strain name. ",
          "They have been replaced with underscores.\n"
        )
      }
      
      # Validate file
      if (is.null(input$genomeFile)) {
        log_text <- paste0(log_text, "Error: No genome file uploaded.")
        output$submitGenomeLog <- renderText(log_text)
        return()
      }
      
      # Process upload
      tryCatch({
        # Call your existing upload function
        result <- processGenomeUpload(
          strain = strain_clean,
          species = species_clean,
          shinyInput = input$genomeFile
        )
        fileNames$teGenomes <- list.files(path = "./data/0_raw", pattern = glob2rx("*a"), recursive = TRUE, full.names = TRUE) %>%
          subset(!grepl(pattern = "RM_", x = ., fixed = TRUE)) #prevent temporal files from RM2
        log_text <- paste0(log_text, "Genome uploaded successfully.\n", result)
        output$submitGenomeLog <- renderText(log_text)
        
        # Trigger table refresh if reactiveVal provided
        if (!is.null(fileNames)) {
          fileNames$refresh <- Sys.time()  # simple reactive trigger
        }
      },
      error = function(e) {
        output$submitGenomeLog <- renderText(
          paste0("Upload failed: ", e$message)
        )
      })
    })
  })
}

