
annotationUI <- function(id) {
  
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel = sidebarPanel(
          width = 4
          , fluidRow(
            column(12, 
              h2("Annotation Pipeline"),
              p("Run RepeatMasker and OneCodeToFindThemAll on your curated library."),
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
            column(4, 
              selectizeInput(ns("rmEngine"), label = "Search Engine", 
                           choices = c("ncbi", "rmblast"), 
                           selected = "rmblast",
                           width = "100%")
            )
            , column(4, 
              numericInput(ns("annCores"), label = "Number of cores", 
                         min = 1, max = parallel::detectCores(), 
                         value = ceiling(min(parallel::detectCores()/2, 10)), 
                         width = "100%")
            )
            , column(4, textInput(ns("teCurator"), label = "Curator ID", placeholder = "ATS"))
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
          )
        )# end of mainPanel
      )# end of sidebarLayout
      ,
      fluidRow(
        column(12,
               uiOutput(ns("genomeBrowserContainer"))
        )
      )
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
    
    # Reactive to check annotation completion status
    annotationStatus <- reactive({
      # First, check if annotation outputs exist on disk
      # This allows detecting previously completed annotations
      status <- check_annotation_complete(fileNames$teAnnotationDir, fileNames$octftaDir)
      
      if (!status$complete) {
        return(list(ready = FALSE, message = status$message))
      }
      
      # Check that genome file exists
      if (is.null(fileNames$teGenome) || !file.exists(fileNames$teGenome)) {
        return(list(ready = FALSE, message = "Genome assembly file not found"))
      }
      
      # If we reach here, annotation is complete (either from current or previous session)
      # Update the state to reflect completion if not already set
      if (!annotationState$completed) {
        annotationState$completed <- TRUE
      }
      
      return(list(ready = TRUE, message = "Ready to display genome browser"))
    })
    
    # Render genome browser container
    output$genomeBrowserContainer <- renderUI({
      status <- annotationStatus()
      
      if (!status$ready) {
        # Show message when annotation is not ready
        return(tags$div(
          style = "padding: 20px; text-align: center; color: #999;",
          status$message
        ))
      }
      
      # Check if JBrowseR package is available before rendering
      if (!requireNamespace("JBrowseR", quietly = TRUE)) {
        return(tags$div(
          class = "alert alert-warning",
          tags$strong("JBrowseR package not installed."),
          tags$p("Please install JBrowseR package to view the genome browser:"),
          tags$code("install.packages('JBrowseR')")
        ))
      }
      
      # Show JBrowseR genome browser when annotation is ready
      tagList(
        h2("Genome Browser"),
        p("Interactive genome browser showing TE annotations. Use the controls to navigate and zoom."),
        tryCatch({
          # Render JBrowseR output
          JBrowseR::JBrowseROutput(ns("jbrowse"), height = "600px")
        }, error = function(e) {
          tags$div(
            class = "alert alert-danger",
            tags$strong("Error loading genome browser:"),
            tags$p(e$message)
          )
        })
      )
    })
    
    # Render JBrowseR genome browser
    output$jbrowse <- JBrowseR::renderJBrowseR({
      # Only render if annotation is ready
      status <- annotationStatus()
      if (!status$ready) {
        return(NULL)
      }
      
      tryCatch({
        # Get paths to annotation files
        genome_file <- fileNames$teGenome
        gff_file <- file.path(fileNames$octftaDir, "element_sorted.gff")
        
        # Parse species and strain for assembly name with fallback
        species <- parsePath(genome_file, 3)
        strain <- parsePath(genome_file, 4)
        
        # Get the original genome filename for display
        original_genome_name <- if (!is.null(fileNames$teGenomeDisplayName)) {
          fileNames$teGenomeDisplayName
        } else {
          basename(genome_file)
        }
        
        # Validate parsed values and provide fallback
        if (is.na(species) || is.na(strain) || species == "" || strain == "") {
          # Use filename as fallback
          assembly_name <- tools::file_path_sans_ext(original_genome_name)
        } else {
          # Use "Species (original_genome_filename)" format
          assembly_name <- paste0(species, " (", original_genome_name, ")")
        }
        
        # Initialize JBrowseR configuration
        config <- initialize_jbrowse_annotation(
          genome_file = genome_file,
          gff_file = gff_file,
          assembly_name = assembly_name
        )
        
        # Create and return JBrowseR instance
        JBrowseR::JBrowseR(
          "View",
          assembly = config$assembly,
          tracks = config$tracks,
          defaultSession = config$default_session
        )
        
      }, error = function(e) {
        # Show error in notification
        showNotification(
          paste("Error initializing genome browser:", e$message),
          type = "error",
          duration = NULL
        )
        return(NULL)
      })
    })
    
  })
}
