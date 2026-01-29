#' Genome Upload UI Module
#'
#' @param id character. Shiny module id.
#'
#' @return UI elements for genome upload
fileUploadUI <- function(
    id
    , showGenome = TRUE
    , showLib = FALSE
    ) {
  ns <- NS(id)
  
  tagList(
    fluidRow(
      column(6,
             if(showGenome){
               fileInput(
                 ns("genomeFile"),
                 "Genome file:",
                 accept = c(".fna", ".fa", ".fasta", ".zip", ".gz")
               )
             }
             , if(showLib) {
               fileInput(
                 ns("libFile")
                 , "Raw lib file"
                 , accept = c(".fa", ".zip", ".gz")
               )
             }
      ),
      column(6,
             textInput(
               ns("species"),
               "Species:",
               placeholder = "Enter species name"
             ),
             textInput(
               ns("strain"),
               "Strain:",
               placeholder = "Enter strain name"
             )
      )
    ),
    actionButton(ns("submit"), "Upload genome"),
    verbatimTextOutput(ns("submitLog"), placeholder = TRUE)
  )
}

#' Genome Upload Server Module
#'
#' @param id character. Shiny module id.
#' @param fileNames reactiveVal or reactiveValues. Optional, a reactive object to trigger table refresh after upload.
#'
#' @return None, handles genome upload and logs
fileUploadServer <- function(id, fileNames = NULL) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    
    observeEvent(input$submit, {
      log_text <- NULL
      
      if (!validateRequiredInputs(input$species, input$strain, session)) {
        return()
      }
      
      species <- sanitize_name(input$species)
      strain  <- sanitize_name(input$strain)
      
      ## ---- genome ----
      req(input$genomeFile)
      
      res <- tryCatch({
        
        genome_dir <- file.path("./data", species, strain, "0_raw")
        ensure_dir(genome_dir)
        
        dest <- file.path(genome_dir, input$genomeFile$name)
        if(file.exists(dest)){
          stop("Genome assembly already exists for this species and strain!")
        }
        file.copy(input$genomeFile$datapath, dest)
        
        dna <- readDNAStringSet(dest)
        validateFasta(dna)
        
        final <- file.path(genome_dir, "assembly_for_TEammo.fasta")
        info  <- cleanFasta(dest, final)
        
        log_text <- "Genome successfully uploaded.\n"
      }, error = function(e) {
        showModal(modalDialog(
          title = "Genome upload failed",
          e$message,
          easyClose = TRUE
        ))
        return(NULL)
      })
      
      if (is.null(res)) return()
      teLog <- NULL
      ## ---- TE library ----
      if (!is.null(input$libFile)) {
        teLog <- tryCatch({
          # User-uploaded libraries use "User" as prefix
          dest <- file.path("./data", species, strain, "RM2_output", "User-families.fa")
          if(file.exists(dest)){
            stop("Raw library already exists for this species and strain!")
          }
          processTELibraryUpload(
            libFile = input$libFile,
            outFile = dest
          )
          # simulate a log file for function getMchStatus
          writeLines("Raw library is a user-uploaded file!", con = file.path(dirname(dest), "user-rmod.log"))
          "Raw library successfully uplodaded.\n"
        }, error = function(e) {
          showModal(modalDialog(
            title = "TE library upload failed",
            e$message,
            easyClose = TRUE
          ))
          return(NULL)
        })
      }
      
      #Update table
      fileNames$teGenomes <- list.files(path = "./data", pattern = "assembly_for_TEammo.fasta$", recursive = TRUE, full.names = TRUE)
      # Update to use suffix-based matching for extensible library naming
      fileNames$teRm2Files <- list.files(path = "./data", pattern = "-families\\.fa$", recursive = TRUE, full.names = TRUE)
      output$submitLog <- renderText(paste0(res, teLog))
      
    })
    
  })
}

