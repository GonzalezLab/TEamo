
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
          , uiOutput(ns("rmPanel"))
          , uiOutput(ns("octftaPanel"))
          , jbrowseUi(ns("JBrowse2"))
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
        "Annotation under execution"
      } else if (annotationState$completed) {
        "Annotation finished"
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
    
    ######-
    #### Inline log panels / spinners for the main panel ----
    ######-

    # Reactive log readers (poll every second while annotation is running;
    # tail to last 50 lines to keep reads efficient for large log files)
    rm_log_lines <- reactive({
      invalidateLater(1000, session)
      rm_log <- file.path(fileNames$teAnnotationDir, "repeatmasker.log")
      if (!annotationState$running || is.null(rm_log) || !file.exists(rm_log)) return(character())
      tail(readLines(rm_log, warn = FALSE), 50)
    })

    octfta_log_lines <- reactive({
      invalidateLater(1000, session)
      path <- fileNames$octftaLog
      if (!annotationState$running || is.null(path) || !file.exists(path)) return(character())
      tail(readLines(path, warn = FALSE), 50)
    })

    # Render log text (dev mode)
    output$rmLogContent <- renderText({
      paste(rm_log_lines(), collapse = "\n")
    })

    output$octftaLogContent <- renderText({
      paste(octfta_log_lines(), collapse = "\n")
    })

    # RepeatMasker panel
    output$rmPanel <- renderUI({
      if (!annotationState$running) return(NULL)

      if (dev_mode) {
        tagList(
          h4("RepeatMasker Log"),
          tags$pre(
            id = ns("rmLogContainer"),
            textOutput(ns("rmLogContent")),
            style = "max-height: 40vh; overflow-y: auto; background-color: #f8f8f8;
                     padding: 10px; border: 1px solid #ddd; font-size: 12px;
                     white-space: pre-wrap;"
          ),
          tags$script(HTML(sprintf(
            "setInterval(function() {
               var el = document.getElementById('%s');
               if (el) { el.scrollTop = el.scrollHeight; }
             }, 500);",
            ns("rmLogContainer")
          )))
        )
      } else {
        tags$div(
          role = "status",
          style = "display: flex; align-items: center; gap: 12px; padding: 12px;
                   border: 1px solid #ddd; border-radius: 4px; margin-bottom: 8px;
                   background: white;",
          icon("spinner", class = "fa-spin", style = "font-size: 24px; flex-shrink: 0;"),
          tags$div(
            tags$strong("RepeatMasker"),
            tags$p("Please wait...", style = "margin: 2px 0 0 0; font-size: 12px; color: #666;")
          )
        )
      }
    })

    # OCTFTA panel
    output$octftaPanel <- renderUI({
      if (!annotationState$running) return(NULL)

      if (dev_mode) {
        tagList(
          h4("OneCodeToFindThemAll Log"),
          tags$pre(
            id = ns("octftaLogContainer"),
            textOutput(ns("octftaLogContent")),
            style = "max-height: 40vh; overflow-y: auto; background-color: #f8f8f8;
                     padding: 10px; border: 1px solid #ddd; font-size: 12px;
                     white-space: pre-wrap;"
          ),
          tags$script(HTML(sprintf(
            "setInterval(function() {
               var el = document.getElementById('%s');
               if (el) { el.scrollTop = el.scrollHeight; }
             }, 500);",
            ns("octftaLogContainer")
          )))
        )
      } else {
        tags$div(
          role = "status",
          style = "display: flex; align-items: center; gap: 12px; padding: 12px;
                   border: 1px solid #ddd; border-radius: 4px; margin-bottom: 8px;
                   background: white;",
          icon("spinner", class = "fa-spin", style = "font-size: 24px; flex-shrink: 0;"),
          tags$div(
            tags$strong("OneCodeToFindThemAll"),
            tags$p("Please wait...", style = "margin: 2px 0 0 0; font-size: 12px; color: #666;")
          )
        )
      }
    })

    jbrowseServer(
      id = "JBrowse2"
      , fileNames = fileNames
    )
    
    
  })
}
