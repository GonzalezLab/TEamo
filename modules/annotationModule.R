
annotationUI <- function(id) {
  
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel = sidebarPanel(
          width = 4
          , fluidRow(
            column(12, 
              h4("Annotation Pipeline"),
              p("Run RepeatMasker and OneCodeToFindThemAll on your curated library."),
              tags$label("Selected Assembly"),
              verbatimTextOutput(ns("selectedAssembly"), placeholder = TRUE),
              tags$label("Selected Library"),
              verbatimTextOutput(ns("selectedLibrary"), placeholder = TRUE)
            )
          )
          , fluidRow(
            column(12, 
              h5("RepeatMasker Configuration"),
              tags$label("RepeatMasker Library Path"),
              verbatimTextOutput(ns("rmLibraryPath"), placeholder = TRUE)
            )
          )
          , fluidRow(
            column(6, 
              selectizeInput(ns("rmSpecies"), label = "Species (optional)", 
                           choices = NULL, 
                           options = list(placeholder = "No species selected"),
                           width = "100%")
            )
            , column(6, 
              actionButton(ns("fetchDfamSpecies"), label = "Fetch Dfam Species", 
                         title = "Download species list from Dfam database",
                         style = "margin-top: 25px;")
            )
          )
          , fluidRow(
            column(6, 
              selectizeInput(ns("rmEngine"), label = "Search Engine", 
                           choices = c("ncbi", "rmblast"), 
                           selected = teGetDefaultRMEngine(),
                           width = "100%")
            )
            , column(6, 
              numericInput(ns("annCores"), label = "Number of cores", 
                         min = 1, max = parallel::detectCores(), 
                         value = ceiling(min(parallel::detectCores()/2, 10)), 
                         width = "100%")
            )
          )
          , fluidRow(
            column(12, textInput(ns("teCurator"), label = "Curator ID", placeholder = "ATS"))
          )
          , fluidRow(
            column(4, actionButton(ns("runAnnotation"), label = "Run Annotation", 
                                  title = "Run RepeatMasker and OneCodeToFindThemAll"))
            , column(4, actionButton(ns("resetAnnotation"), label = "Reset", 
                                    title = "Reset annotation results"))
            , column(2, infoButtonUI(ns("annInfo"), label = "Help"))
          )
        )# end of sidebarPanel
        , mainPanel = mainPanel(
          width = 8,
          fluidRow(
            column(12,
              h4("Annotation Status"),
              verbatimTextOutput(ns("annotationStatus"), placeholder = TRUE)
            )
          ),
          fluidRow(
            column(12,
              uiOutput(ns("genomeBrowser"))
            )
          )
        )# end of mainPanel
      )# end of sidebarLayout
    )
  )
}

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
    
    # Reactive values to store annotation state
    annotationState <- reactiveValues(
      running = FALSE,
      completed = FALSE,
      repeatmaskerLog = NULL,
      onecodeLog = NULL
    )
    
    # Display selected assembly information
    output$selectedAssembly <- renderText({
      if (!is.null(fileNames$teGenome) && file.exists(fileNames$teGenome)) {
        species <- parsePath(fileNames$teGenome, 3)
        strain <- parsePath(fileNames$teGenome, 4)
        paste0(species, " / ", strain)
      } else {
        "No assembly selected"
      }
    })
    
    # Display selected library information
    output$selectedLibrary <- renderText({
      if (!is.null(teLibs$teFinalNR) && length(teLibs$teFinalNR) > 0) {
        paste0("Final library: ", length(teLibs$teFinalNR), " elements")
      } else {
        "No curated library available"
      }
    })
    
    # Display RepeatMasker library path
    output$rmLibraryPath <- renderText({
      if (!is.null(fileNames$teFinalLib) && file.exists(fileNames$teFinalLib)) {
        fileNames$teFinalLib
      } else {
        "No library path available"
      }
    })
    
    # Initialize available engines
    observe({
      engines <- teGetRMEngines()
      default_engine <- teGetDefaultRMEngine()
      updateSelectizeInput(session, "rmEngine", choices = engines, selected = default_engine)
    })
    
    # Fetch Dfam species button handler
    observeEvent(input$fetchDfamSpecies, {
      showModal(modalDialog(
        title = "Fetch Dfam Species",
        p("Fetching available species from Dfam..."),
        footer = NULL
      ))
      
      tryCatch({
        species_list <- teDfamSpecies()
        updateSelectizeInput(session, "rmSpecies", 
                           choices = c("", species_list),
                           selected = "")
        removeModal()
        showNotification("Species list updated", type = "message")
      }, error = function(e) {
        removeModal()
        showNotification(paste("Failed to fetch species:", e$message), type = "error")
      })
    })
    
    # Display annotation status
    output$annotationStatus <- renderText({
      if (annotationState$running) {
        "Annotation in progress..."
      } else if (annotationState$completed) {
        "Annotation completed successfully"
      } else {
        "Ready to run annotation"
      }
    })
    
    # Run annotation button handler
    observeEvent(input$runAnnotation, {
      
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
      
      # Check that curation is finished (status = 11)
      currentStatus <- getMchStatus(fileNames)
      if (currentStatus != 11) {
        showModal(modalDialog(
          title = "Curation Not Finished",
          "Please finish the curation process in MCHelper before running annotation.",
          footer = modalButton("Close")
        ))
        return()
      }
      
      # Check if annotation has already been run to prevent double execution
      if (!is.null(fileNames$octftaDir) && dir.exists(fileNames$octftaDir)) {
        gff_file <- file.path(fileNames$octftaDir, "element_sorted.gff")
        if (file.exists(gff_file)) {
          showModal(modalDialog(
            title = "Annotation Already Exists",
            "Annotation has already been run for this sample. Reset the annotation if you want to run it again.",
            footer = modalButton("Close")
          ))
          return()
        }
      }
      
      # Start annotation process
      annotationState$running <- TRUE
      annotationState$completed <- FALSE
      
      # Create log file paths
      rm_log <- file.path(fileNames$teAnnotationDir, "repeatmasker.log")
      
      # Show log panel for RepeatMasker
      logPanelServer(
        id = "rm_log_panel",
        log_path = rm_log,
        title = "RepeatMasker Progress",
        nLines = 50,
        refresh_ms = 500,
        finished_token = "RepeatMasker completed at:"
      )
      
      # Run RepeatMasker
      tryCatch({
        # Get species parameter (NULL if empty string or not selected)
        species_param <- if (is.null(input$rmSpecies) || input$rmSpecies == "") {
          NULL
        } else {
          input$rmSpecies
        }
        
        run_repeatmasker(
          genome = fileNames$teGenome,
          library = fileNames$teFinalLib,
          cores = input$annCores,
          outdir = fileNames$teAnnotationDir,
          engine = input$rmEngine,
          species = species_param
        )
        annotationState$repeatmaskerLog <- "RepeatMasker completed"
      }, error = function(e) {
        showNotification(paste("RepeatMasker error:", e$message), type = "error")
        annotationState$running <- FALSE
        return()
      })
      
      # Show log panel for OneCode dictionary building
      logPanelServer(
        id = "onecode_dict_log_panel",
        log_path = fileNames$octftaBuildLog,
        title = "Building Dictionary",
        nLines = 50,
        refresh_ms = 500,
        finished_token = "Dictionary building completed"
      )
      
      # Run OneCodeToFindThemAll dictionary building
      tryCatch({
        run_onecode_dictionary(
          rm_output = fileNames$teAnnotationDir
          , outdir = fileNames$octftaDir
          , logFile = fileNames$octftaBuildLog
        )
      }, error = function(e) {
        showNotification(paste("OneCode dictionary error:", e$message), type = "error")
        annotationState$running <- FALSE
        return()
      })
      
      # Show log panel for OneCode main pipeline
      logPanelServer(
        id = "onecode_log_panel",
        log_path = fileNames$octftaLog,
        title = "OneCodeToFindThemAll Progress",
        nLines = 50,
        refresh_ms = 500,
        finished_token = "OneCodeToFindThemAll pipeline completed successfully"
      )
      
      # Run OneCode main pipeline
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
        annotationState$onecodeLog <- "OneCodeToFindThemAll completed"
      }, error = function(e) {
        showNotification(paste("OneCodeToFindThemAll error:", e$message), type = "error")
        annotationState$running <- FALSE
        return()
      })
      
      annotationState$running <- FALSE
      annotationState$completed <- TRUE
      
      showNotification("Annotation completed successfully", type = "message")
    })
    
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
      annotationState$running <- FALSE
      annotationState$completed <- FALSE
      annotationState$repeatmaskerLog <- NULL
      annotationState$onecodeLog <- NULL
      
      # Remove entire Annotation folder (both RM and OCTFTA subdirectories)
      annotation_parent <- file.path(fileNames$teBase, "Annotation")
      if (dir.exists(annotation_parent)) {
        unlink(annotation_parent, recursive = TRUE)
        cat("Removed annotation folder:", annotation_parent, "\n")
      }
      
      removeModal()
      showNotification("Annotation reset successfully", type = "message")
    })
    
    # Render genome browser when annotation is completed
    output$genomeBrowser <- renderUI({
      if (annotationState$completed) {
        tagList(
          h4("Genome Browser"),
          p("JBrowse2 genome browser will be displayed here once annotation is complete."),
          # Placeholder for JBrowse2R integration
          # When JBrowse2R is available, use:
          # JBrowse2R::JBrowse2Output(ns("jbrowse"))
          tags$div(
            style = "border: 2px dashed #ccc; padding: 20px; text-align: center; background-color: #f9f9f9;",
            tags$h5("JBrowse2 Genome Browser Placeholder"),
            tags$p("Genome browser visualization will be integrated here using JBrowse2R package."),
            tags$p("Annotation results location:", tags$code(fileNames$teAnnotationDir))
          )
        )
      } else {
        tags$div(
          style = "padding: 20px; text-align: center; color: #999;",
          "Run annotation to view genome browser"
        )
      }
    })
    
  })
}
