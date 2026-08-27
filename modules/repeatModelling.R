
#' Repeat Modelling UI Module
#'
#' Placeholder UI function for the repeat-modelling module. The module shows
#' its configuration dialog directly from the server via \code{showModal()};
#' no persistent UI elements are rendered.
#'
#' @param id Character. Shiny module namespace ID.
#'
#' @return \code{NULL} (no persistent UI elements).
repeatModellingUI <- function(id) {
  
}


#' Repeat Modelling Server Module
#'
#' Presents a modal dialog allowing the user to choose repeat-finding tools
#' (RepeatModeler2 is mandatory; Heliano is optional) and the number of CPU
#' cores, then launches the selected tools as background processes.
#' Log panels for RM2 and Heliano are inserted via \code{logPanelServer}.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileNames A \code{reactiveValues} (or plain list) containing all
#'   pipeline file paths as populated by \code{updateFileNames()}.
#' @param masterTable Data frame. The current master table (used for display
#'   context; not directly modified by this module).
#' @param selectedRow Integer. 1-based index of the selected row in the master
#'   table.
#' @param modal Logical. Whether to show modal spinners. Default is \code{TRUE}.
#' @param mchStatus Reactive value holding the current pipeline status code.
#'
#' @return None. Called for side-effects.
repeatModellingServer <- function(id, fileNames, masterTable, selectedRow, modal = TRUE, mchStatus) {
  moduleServer(id, function(input, output, session){
    ns <- NS(id)
    showModal(modalDialog(
      title = "Select the tools for de novo TE discovery"
      , tagList(
        numericInput(ns("nCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = min(10, ceiling(parallel::detectCores()/2)))
        , tags$div(
          tags$label(tags$span("Mandatory tools"))
          , br()
          , tags$input(
            type = "checkbox"
            , checked = TRUE
            , disabled = TRUE
          )
          , tags$a("RepeatModeler2 from Dfam consortium. Mandatory for a broad repetitive elements library", href = "https://www.pnas.org/doi/10.1073/pnas.1921046117", target = "_blank")
        )
        , checkboxGroupInput(
          inputId = ns("repeatTools"), label = "Optional repeat finding tools"
          , choiceValues = list(
            "Heliano"
            , "HiTE"
          )
          , choiceNames = list(
            tags$a("Heliano for helitron-like enrichment", href = "https://doi.org/10.1093/nar/gkae679", target = "_blank")
            , tags$a("HiTE for overall enrichment", href = "https://doi.org/10.1038/s41467-024-49912-8", target = "_blank")
          )
          , selected = c("Heliano")  # Only select values from choiceValues
        )
      )
      , footer = tagList(
        actionButton(ns("repRun"), label = "Run")
        , modalButton("Cancel")
      )
    ))
    
    observeEvent(input$repRun, {
      message("Executing Repeat finding tools")
      #Remove the modal
      removeModal()
      dir.create(fileNames$rm2Dir, recursive = TRUE)
      selectedTools <- c(
        "RM2" #fixed as it is fixed also in the UI
        , input$repeatTools
      )
      
      # Generate dynamic library filename based on selected tools
      libraryFile <- generate_library_name(selectedTools)
      message("Raw library will be saved as: ", libraryFile)
      
      # run_repeat_modeling(fileNames, nCores = nCores(), modal = TRUE)
      
      helLog <- file.path(
        dirname(fileNames$helOutDir) #parent heliano directory
        , "heliano.log"
      )
      
      if("Heliano" %in% selectedTools) {
        run_heliano(
          teGenome = fileNames$teGenome
          , outDir = fileNames$helOutDir
          , nCores = input$nCores
          , modal = modal
          , logFile = helLog
          , libraryFile = libraryFile
        )
      } else {
        # Create a fake log
        writeLines(
          c("Heliano is not selected in this run")
          , helLog
        )
      }
      
      if("RM2" %in% selectedTools) {
        strain <- fileNames$teGenome %>% parsePath(position = 4)
        species <- fileNames$teGenome %>% parsePath(position = 3)
        sample_id <- paste0(species, "_", strain)
        rm2Log <- file.path(fileNames$rm2Dir, paste0(sample_id, "-rmod.log"))
        

        
        if(file.exists(rm2Log)) {
          message("RM2 has finished")
          rm2TmpLog <- rm2Log
        } else {
          
          create_db(
            teGenome = fileNames$teGenome
            , outDir = fileNames$rm2Dir
            , strain = sample_id
            , modal = modal
          )
          
          rm2TmpLog <- run_RM2(
            outDir = fileNames$rm2Dir
            , strain = sample_id
            , nCores = input$nCores
            , modal = modal
            , libraryFile = libraryFile
          )
        }
        logPanelServer(
          id = "RM2_running", log_path = rm2TmpLog, title = "RM2 is running!", finished_token = "Program Time:"
        )
        logPanelServer(
          id = "heliano_run", log_path = helLog, title = "Heliano information", finished_token = "Consensus sequences got constructed!"
        ) #heliano on top
      }
      
      hite_log <- file.path(fileNames$rm2Dir, "hite.log")
      
      if("HiTE" %in% selectedTools) {
          run_HiTE(
            teGenome = fileNames$teGenome
            , outDir = fileNames$hiteDir
            , nCores = input$nCores
            , logFile = hite_log
            , libraryFile = libraryFile
          )
        logPanelServer(
          id = "hite_run", log_path = hite_log, title = "HiTE information", finished_token = "Test" 
        )
      }
      
    })
  })#end of moduleServer
} #end of server function
