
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
            column(4, numericInput(ns("annCores"), label = "Number of cores", 
                                  min = 1, max = parallel::detectCores(), 
                                  value = ceiling(min(parallel::detectCores()/2, 10)), 
                                  width = "100%"))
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
      
      # Start annotation process
      annotationState$running <- TRUE
      annotationState$completed <- FALSE
      
      showModal(modalDialog(
        title = "Starting Annotation",
        "Annotation process is starting. This may take a while...",
        footer = NULL
      ))
      
      # Run RepeatMasker (stub)
      tryCatch({
        run_repeatmasker(
          genome = fileNames$teGenome,
          library = fileNames$teFinalLib,
          cores = input$annCores,
          outdir = fileNames$teAnnotationDir
        )
        annotationState$repeatmaskerLog <- "RepeatMasker completed (stub)"
      }, error = function(e) {
        showNotification(paste("RepeatMasker error:", e$message), type = "error")
        annotationState$running <- FALSE
        return()
      })
      
      # Run OneCodeToFindThemAll (stub)
      tryCatch({
        run_onecode_dictionary(
          rm_output = fileNames$teAnnotationDir
          , outdir = fileNames$octftaDir # <-  "./data/dev/dev/Annotation/OCTFTA"
          , logFile =  fileNames$octftaBuildLog # <- "./data/dev/dev/Annotation/OCTFTA/build_dictionary.log"
        )
        run_onecode(
          rm_clean = fileNames$octftaClean # <- "./data/dev/dev/Annotation/OCTFTA/RM-clean.out"
          , dict_file = fileNames$octftaDict # <- "./data/dev/dev/Annotation/OCTFTA/octfta_dict.txt"
          , outdir = fileNames$octftaDir # <- "./data/dev/dev/Annotation/OCTFTA"
          , cores = input$annCores
          , use_unknown = TRUE
          , strict = TRUE
          , logFile = fileNames$octftaLog #<- "./data/dev/dev/Annotation/OCTFTA/octfta.log"
          , curator = input$teCurator
        )
        annotationState$onecodeLog <- "OneCodeToFindThemAll completed (stub)"
      }, error = function(e) {
        showNotification(paste("OneCodeToFindThemAll error:", e$message), type = "error")
        annotationState$running <- FALSE
        return()
      })
      
      annotationState$running <- FALSE
      annotationState$completed <- TRUE
      
      removeModal()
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
      
      # Remove annotation output directory if it exists
      if (!is.null(fileNames$teAnnotationDir) && dir.exists(fileNames$teAnnotationDir)) {
        unlink(fileNames$teAnnotationDir, recursive = TRUE)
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
