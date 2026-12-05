
#' Annotation Module UI
#'
#' Renders the annotation tab allowing users to run RepeatMasker and
#' OneCodeToFindThemAll on the final curated TE library, then view results
#' in the integrated JBrowse2 genome browser.
#'
#' @param id Character. Shiny module namespace ID.
#'
#' @return A \code{tagList} of UI elements.
annotationUI <- function(id) {
  
  ns <- NS(id)
  
  tagList(
    fluidRow(
      h2("Run RepeatMasker and OneCodeToFindThemAll on your curated TE library.")
      , sidebarLayout(
        sidebarPanel = sidebarPanel(
          width = 2
          , fluidRow(
              column(8, h3("RepeatMasker Configuration"))
              , column(2, infoButtonUI(ns("annInfo"), label = "Help"))
          )
          , fluidRow(
                tags$label("TE Library"),
                verbatimTextOutput(ns("rmLibraryPath"), placeholder = TRUE)
              )
          , fluidRow(
              selectizeInput(ns("rmEngine"), label = "Search Engine", 
                           choices = c("ncbi", "rmblast"), 
                           selected = "rmblast",
                           width = "100%")
          )
        , fluidRow(
              column(6, 
              numericInput(ns("annCores"), label = "Number of cores", 
                         min = 1, max = parallel::detectCores(), 
                         value = ceiling(min(parallel::detectCores()/2, 10)), 
                         width = "100%")
            )
            , column(6, textInput(ns("teCurator"), label = "Curator ID", placeholder = "ATS"))
            )
          , fluidRow(
            column(6, actionButton(ns("runAnnotation"), label = "Run Annotation", 
                                  title = "Run RepeatMasker and OneCodeToFindThemAll"))
            , column(6, actionButton(ns("resetAnnotation"), label = "Reset", 
                                    title = "Reset annotation results"))
          )
        , fluidRow(
          column(12,
                 h4("Annotation Status"),
                 verbatimTextOutput(ns("annotationStatus"), placeholder = TRUE)
          )
        )
        )# end of sidebarPanel
        , mainPanel = mainPanel(
          width = 10
          , uiOutput(ns("JBrowse2"))
        )# end of mainPanel
      )# end of sidebarLayout
    )
  )
}


#' Annotation Module Server
#'
#' Handles the annotation workflow: runs RepeatMasker on the curated library,
#' builds the OneCodeToFindThemAll dictionary, runs the full OCTFTA pipeline,
#' and launches the JBrowse2 viewer once annotation is complete.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileNames A \code{reactiveValues} (or plain list) containing all
#'   pipeline file paths as populated by \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param nCores Integer. Number of CPU cores to use.
#' @param mchStatus Reactive value holding the current pipeline status code.
#' @param currentAssembly Optional reactive expression returning the currently
#'   selected assembly identifier. Used to scope JBrowse2 instances per assembly.
#' @param md_path Optional character string. Path to a Markdown help file.
#'
#' @return None. Called for side-effects.
annotationServer <- function(
    id, fileNames, teLibs, nCores, mchStatus, currentAssembly = NULL, md_path = NULL) {
  moduleServer(id, function(input, output, session){
    
    ns <- session$ns
    
    # Show help documentation
    markdownInfoServer(
      id = "annInfo",
      md_path = md_path,
      title = "Annotation Help"
    )
    
    # Reactive values to store annotation state ----
    rmState <- reactiveVal(FALSE)
    octftaDictState <- reactiveVal(FALSE)
    octftaState <- reactiveVal(FALSE)
    annotationState <- reactiveVal("Ready to run annotation")
    
    # Outputs ----
    
    # Display RepeatMasker library path
    output$rmLibraryPath <- renderText({
      if (!is.null(fileNames$teFinalLib) && file.exists(fileNames$teFinalLib)) {
        fileNames$teFinalLib %>% basename()
      } else {
        "No library path available"
      }
    })
    
    
    # Display annotation status
    output$annotationStatus <- renderText({
      annotationState()
    })
    
    # Run annotation ----
    observeEvent(input$runAnnotation, {
      
      if (!requireTeamoModule("annotation")) return()
      
      # Validate that we have required inputs
      if (is.null(fileNames$teGenome) || !file.exists(fileNames$teGenome)) {
        showModal(modalDialog(
          title = "No Assembly Selected",
          "Please select an assembly from the MCHelper section first.",
          footer = modalButton("Close")
        ))
        return()
      }
      
      if (is.null(teLibs$teFinalNR) || length(teLibs$teFinalNR) == 0) {
        showModal(modalDialog(
          title = "No Curated Library",
          "Please complete the curation process in MCHelper first.",
          footer = modalButton("Close")
        ))
        return()
      }
      
      # Check that curation is finished (status >= 9)
      currentStatus <- getMchStatus(fileNames)
      if (currentStatus < 9) {
        showModal(modalDialog(
          title = "Curation Not Finished",
          "Please finish the curation process in MCHelper before running annotation.",
          footer = modalButton("Close")
        ))
        return()
      }
      
      # Start annotation process
      annotationState("Annotation in progress...")
      
      
      ## Run RepeatMasker ----
      tryCatch({
        # Get species parameter (NULL if empty string or not selected)
        species_param <- if (is.null(input$rmSpecies) || input$rmSpecies == "") {
          NULL
        } else {
          input$rmSpecies
        }
        # req(!file.exists(rm_log))
        run_repeatmasker(
          genome = fileNames$teGenome,
          library = fileNames$teFinalLib,
          cores = input$annCores,
          outdir = fileNames$teRmDir,
          engine = input$rmEngine,
          species = species_param
        )
        # Show log panel for RepeatMasker
        logPanelServer(
          id = "rm_log_panel",
          log_path = fileNames$teRmLog,
          title = "RepeatMasker Progress",
          nLines = 50,
          refresh_ms = 500,
          finished_token = "RepeatMasker completed at:"
          , trigger = rmState
        )
      }, error = function(e) {
        showNotification(paste("RepeatMasker error:", e$message), type = "error")
        return()
        })
    })
    
    ## Run OneCodeToFindThemAll dictionary building----
    observeEvent(rmState(), {
      req(rmState())
      tryCatch({
        run_onecode_dictionary(
          rm_output = fileNames$teRmDir
          , outdir = fileNames$octftaDir
          , logFile = fileNames$octftaBuildLog
        )
        # Show log panel for OneCode dictionary building
        logPanelServer(
          id = "onecode_dict_log_panel",
          log_path = fileNames$octftaBuildLog,
          title = "Building Dictionary",
          nLines = 50,
          refresh_ms = 500,
          finished_token = "Dictionary building completed"
          , trigger = octftaDictState
        )
      }, error = function(e) {
        showNotification(paste("OneCode dictionary error:", e$message), type = "error")
        return()
      })
    })
    
    ## Run OneCode main pipeline ----
    observeEvent(octftaDictState(), {
      req(octftaDictState())
      message("OCTFTA dictionary created")
      tryCatch({
        run_onecode(
          rm_clean = fileNames$octftaClean
          , dict_file = fileNames$octftaDict
          , outdir = fileNames$octftaDir
          , cores = input$annCores
          , use_unknown = TRUE
          , strict = TRUE
          , logFile = fileNames$octftaLog
          , curator = input$teCurator
        )
        # Show log panel for OneCode main pipeline
        logPanelServer(
          id = "onecode_log_panel",
          log_path = fileNames$octftaLog,
          title = "OneCodeToFindThemAll Progress",
          nLines = 50,
          refresh_ms = 500,
          finished_token = "OneCodeToFindThemAll pipeline completed successfully"
          , trigger = octftaState
        )
      }, error = function(e) {
        showNotification(paste("OneCodeToFindThemAll error:", e$message), type = "error")
        return()
      })
    })

    # Annotation Reset ----
    # Reset annotation button handler
    observeEvent(input$resetAnnotation, {
      showModal(modalDialog(
        title = "Reset Annotation",
        "Are you sure you want to reset the annotation results? This will delete all annotation outputs.",
        footer = tagList(
          modalButton("Cancel"),
          actionButton(ns("confirmReset"), "Reset", class = "btn-danger")
        )
      ))
    })
    
    observeEvent(input$confirmReset, {
      # Reset annotation state
      annotationState("Ready to run annotation")
      # Remove entire Annotation folder (both RM and OCTFTA subdirectories)
      annotation_parent <- file.path(fileNames$teAnnotationDir)
      if (dir.exists(annotation_parent)) {
        unlink(annotation_parent, recursive = TRUE)
        cat("Removed annotation folder:", annotation_parent, "\n")
      }
      
      removeModal()
      showNotification("Annotation reset successfully", type = "message")
      rmState(FALSE)
      octftaDictState(FALSE)
      octftaState(FALSE)
    })
    
    
    # Show JBrowse2 ----
    ## JBrowse2 UI ----
    output$JBrowse2 <- renderUI({
      req(octftaState())
      annotationId <- if(!is.null(currentAssembly) && !is.null(currentAssembly())) {
        paste0("jbrowse2", gsub("/", "-", currentAssembly()))
      } else {
        "annotation"
      }
      jbrowseUi(
        id = session$ns(annotationId)
      )
    })
    
    ## Jbrowse2 Server ----
    observe({
      req(octftaState())
      annotationState("Annotation finished")
      annotationId <- if(!is.null(currentAssembly) && !is.null(currentAssembly())) {
        paste0("jbrowse2", gsub("/", "-", currentAssembly()))
      } else {
        "annotation"
      }

      jbrowseServer(
        id = annotationId
        , fileNames = fileNames
      )
    })
    
    
  })
}
