#' Genome Upload UI Module
#'
#' Renders file upload controls for a genome assembly and optionally a raw TE
#' library, together with species and strain text inputs.
#'
#' @param id Character. Shiny module namespace ID.
#' @param showGenome Logical. Whether to show the genome file input.
#'   Default is \code{TRUE}.
#' @param showLib Logical. Whether to show the raw TE library file input.
#'   Default is \code{FALSE}.
#'
#' @return A \code{tagList} of UI elements.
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
    actionButton(ns("submit"), "Upload data"),
    verbatimTextOutput(ns("submitLog"), placeholder = TRUE)
  )
}

#' Genome Upload Server Module
#'
#' Handles genome assembly and optional TE library file uploads. Validates the
#' species and strain inputs, sanitises filenames, copies files to the TEamo
#' data directory, cleans FASTA headers, and refreshes the master file list.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileNames A \code{reactiveValues} object whose \code{teGenomes},
#'   \code{teOriginalGenomes}, and \code{teRm2Files} slots are updated after
#'   a successful upload to trigger a master-table refresh.
#'
#' @return None. Called for side-effects.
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
        
        final <- file.path(genome_dir, "assembly_for_TEamo.fasta")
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
          # User-uploaded libraries use "User" as prefix with -rawLib.fa suffix
          dest <- file.path("./data", species, strain, "RM2_output", "User-rawLib.fa")
          if(file.exists(dest)){
            stop("Raw library already exists for this species and strain!")
          }
          processTELibraryUpload(
            libFile = input$libFile,
            outFile = dest
          )
          # simulate a log file for function getMchStatus
          writeLines("Raw library is a user-uploaded file!", con = file.path(dirname(dest), paste0(species, "_", strain, "-rmod.log")))
          "Raw library successfully uploaded.\n"
        }, error = function(e) {
          showModal(modalDialog(
            title = "TE library upload failed",
            e$message,
            easyClose = TRUE
          ))
          return(NULL)
        })
      }
      
      #Update table with refreshed file lists
      refreshedFiles <- initFiles()
      fileNames$teGenomes <- refreshedFiles$teGenomes
      fileNames$teOriginalGenomes <- refreshedFiles$teOriginalGenomes
      fileNames$teRm2Files <- refreshedFiles$teRm2Files
      output$submitLog <- renderText(paste0(res, teLog))
      
    })
    
  })
}

