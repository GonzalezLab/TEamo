

source("R/incompleteModels_helpers.R")

incompleteModelsUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel(
          width = 4,
          
          h5("Incomplete models"),
          
          verbatimTextOutput(ns("inputLib"), placeholder = TRUE),
          
          fluidRow(
            column(6,
                   actionButton(ns("run"), "Run Incomplete\nModels")
            ),
            column(6,
                   actionButton(ns("restart"), "Restart")
            )
          ),
          
          verbatimTextOutput(ns("teMchDb")),
          hr(),
          textOutput(ns("status"))
          , tableOutput(ns("teStats"))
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


incompleteModelsBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}


incompleteModelsServer <- function(id, fileNames, teLibs, params, modal = TRUE, mchStatus) {
  moduleServer(id, function(input, output, session) {
    
    state <- incompleteModelsBehaviour()
    
    ## ---- Outputs ----
    output$inputLib <- renderText({
      fileNames$teIncompleteModelsLib
    })
    
    output$teMchDb <- renderPrint(fileNames$te70InputDb)
    
    output$status <- renderText({
      if (state$running) {
        "Running completeModels..."
      } else if (!is.null(state$error)) {
        paste("Error:", state$error)
      } else if (state$completed) {
        "Incomplete Models finished successfully"
      } else {
        "Idle"
      }
    })
    
    output$libPlot <- renderPlotly({
      tePlotLib(list(
        teLibs$teAutoCuratedLib,
        teLibs$teIncompleteModelsLib
        , teLibs$teIncompleteRecovLib
      ))
    })
    
    output$teStats <- renderTable({
      teList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teList[grep(names(teList), pattern = "CuratedLib|Incomplete", value = TRUE)])
    }, rownames = TRUE)
    
    ## ---- Restart Manual curation ----
    observeEvent(input$restart, {
      state$running   <- FALSE
      state$completed <- FALSE
      state$error     <- NULL
      showModal(modalDialog(
        title = paste0("Removing 808080 models for ", fileNames$teCompleteModelsLib)
      ))
      restart_incomplete_models(fileNames, teLibs)
      mchStatus(getMchStatus(fileNames))
    })
    
    ## ---- Run Pipeline ----
    observeEvent(input$run, {
      if(file.exists(fileNames$teIncompleteNon80Log)) {
        logFile <- readLines(fileNames$teIncompleteNon80Log)
        if(logFile[length(logFile)] == "MCHelper with TE-Aid successfully run") {
          state$completed <- TRUE
        } else {
          logModalServer("mchInc", log_path = fileNames$teIncompleteNon80Log, title = "MI module still running...")
        }
      } else if(getMchStatus(fileNames) == 9) {
        fn <- fileNames
        showModal(modalDialog(
          title = paste("Running Complete models pipeline")
          , tags$div(
            style = "text-align: center;",
            icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
            tags$p("Please be patient")
          )
          , footer = NULL
          , easyClose = FALSE
        ))
        future({
          run_808080_pipeline(
            teLib = fn$teIncompleteModelsLib
            , fileNames = fn
            , teLibs = teLibs
            , cores = params$cores
            , dbFile = fn$te70InputDb
            , blastFile = fn$teIncompleteBlast
            , blastLog = fn$teIncompleteBlastLog
            , assignLog = fn$teIncompleteAssignLog
            , non80Lib = fn$teIncompleteNon80
            , tmpLib = fn$teIncompleteNon80Tmp
            , miDir = fn$teIncompleteMiDir
            , mchLog = fn$teIncompleteNon80Log
            , modal = modal
          )
          TRUE
        }) %...>% {
          message("Incomplete Models pipeline completed")
        } %...!% {
          
          # ERROR
          state$error <- .$message
          message("Pipeline failed")
          
        }
      }
    })
    
    #############-
    # MI module ----
    #############-
    output$manualInspection <- renderUI({

      req(state$completed)

      manualInspectionUI(
        session$ns("inspection"),
        showTrim     = TRUE,
        showDiscard  = TRUE,
        showStand    = FALSE,
        showAnnotate = TRUE
      )
    })

    #############-
    # MI server ----
    #############-

    observeEvent(state$completed, {
      req(state$completed)
      # teList <- reactiveValuesToList(teLibs)
      manualInspectionServer(
        id = "inspection"
        , fileName = reactive(fileNames$teIncompleteNon80Tmp)
        , genome = reactive(fileNames$teGenome)
        , fileNames = fileNames
        # , teStats = teList[grep(names(teList), pattern = "Complete|80Lib|80Tmp|Stand", value = TRUE)]
        , mchStatus = mchStatus
        , teLibs = teLibs
      )
    })
  })
}

