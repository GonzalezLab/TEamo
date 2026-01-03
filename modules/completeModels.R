
source("R/completeModels_helpers.R")

completeModelsUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel(
          width = 4,
          
          h5("Complete models"),
          
          verbatimTextOutput(ns("inputLib"), placeholder = TRUE),
          
          fluidRow(
            column(6,
                   actionButton(ns("run"), "Run completeModels")
            ),
            column(6,
                   actionButton(ns("restart"), "Restart")
            )
          ),
          
          hr(),
          textOutput(ns("status"))
        ),
        
        mainPanel(
          plotlyOutput(ns("libPlot"))
          # , tableOutput(ns("teCurationStats"))
        )
      )
    )
    , uiOutput(ns("manualInspection"))
  )
}


completeModelsBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}


completeModelsServer <- function(id, fileNames, teLibs, params) {
  moduleServer(id, function(input, output, session) {
    
    state <- completeModelsBehaviour()
    
    ## ---- Outputs ----
    output$inputLib <- renderText({
      fileNames$teCompleteModelsLib
    })
    
    output$status <- renderText({
      if (state$running) {
        "Running completeModels..."
      } else if (!is.null(state$error)) {
        paste("Error:", state$error)
      } else if (state$completed) {
        "CompleteModels finished successfully"
      } else {
        "Idle"
      }
    })
    
    output$libPlot <- renderPlotly({
      tePlotLib(list(
        teLibs$teAutoCuratedLib,
        teLibs$te80Lib
      ))
    })
    
    ## ---- Restart Manual curation ----
    observeEvent(input$restart, {
      state$running   <- FALSE
      state$completed <- FALSE
      state$error     <- NULL
      showModal(modalDialog(
        title = paste0("Removing 808080 models for ", fileNames$teCompleteModelsLib)
      ))
      restart_complete_models(fileNames, teLibs)
    })
    
    ## ---- Run Pipeline ----
    observeEvent(input$run, {
      
      req(!state$running)
      
      state$running <- TRUE
      state$error <- NULL
      
      tryCatch({
        validate_complete_models(fileNames, teLibs)
        run_complete_models_pipeline(
          fileNames = fileNames,
          teLibs    = teLibs,
          params    = params
        )
        state$completed <- TRUE
      }, error = function(e) {
        state$error <- e$message
      })
      
      state$running <- FALSE
    })
    
    # When pipeline is completed ----
    observeEvent(state$completed, {
      req(state$completed)
      teList <- reactiveValuesToList(teLibs)
      manualInspectionServer(
        id = "inspection"
        , fileName = reactive(fileNames$teNon80Lib)
        , teLib = reactive(teLibs$teNon80TmpLib)
        , teStats = teList[grep(names(teList), pattern = "Complete|80Lib|80Tmp|Stand", value = TRUE)]
      )
    })
    
    ## ---- Submodulo UI ----
    output$manualInspection <- renderUI({
      req(state$completed)
      output$manualInspection <- renderUI({
        req(state$completed)
        
        manualInspectionUI(
          session$ns("inspection"),
          showTrim     = TRUE,
          showDiscard  = FALSE,
          showStand    = TRUE,
          showAnnotate = TRUE
        )
      })
    })
  })
}

