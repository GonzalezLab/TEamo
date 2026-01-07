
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


completeModelsBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}


completeModelsServer <- function(id, fileNames, teLibs, nCores, modal = TRUE, mchStatus) {
  moduleServer(id, function(input, output, session) {
    
    state <- completeModelsBehaviour()
    
    ## ---- Outputs ----
    output$inputLib <- renderText({
      fileNames$teCompleteModelsLib
    })
    output$teMchDb <- renderPrint(fileNames$teMchDb)
    
    output$status <- renderText({
      if (state$running) {
        "Running completeModels..."
      } else if (!is.null(state$error)) {
        paste("Error:", state$error)
      } else if (state$completed) {
        "Complete Models finished successfully"
      } else {
        "Idle"
      }
    })
    
    output$libPlot <- renderPlotly({
      tePlotLib(list(
        teLibs$teAutoCuratedLib,
        teLibs$teCompleteModelsLib,
        teLibs$te80Lib,
        teLibs$te80RecovLib
      ))
    })
    
    output$teStats <- renderTable({
      teList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teList[grep(names(teList), pattern = "CuratedLib|Complete|80", value = TRUE)])
    }, rownames = TRUE)
    
    ## ---- Restart Manual curation ----
    observeEvent(input$restart, {
      state$running   <- FALSE
      state$completed <- FALSE
      state$error     <- NULL
      showModal(modalDialog(
        title = paste0("Removing 808080 models for ", fileNames$teCompleteModelsLib)
      ))
      restart_complete_models(fileNames, teLibs)
      mchStatus(getMchStatus(fileNames))
    })
    
    ## ---- Run Pipeline ----
    observeEvent(input$run, {
      fn <- fileNames
      if(getMchStatus(fileNames) == 5) {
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
            teLib = fileNames$teCompleteModelsLib
            , fileNames = fileNames
            , teLibs = teLibs
            , cores = nCores
            , dbFile = fileNames$teMchDb
            , blastFile = fileNames$te80Blast
            , blastLog = fileNames$te80BlastLog
            , assignLog = fileNames$te80AssignLog
            , non80Lib = fileNames$teNon80Lib
            , tmpLib = fileNames$teNon80TmpLib
            , miDir = fileNames$te80OutDir
            , mchLog = fileNames$te80MchLog
            , modal = TRUE
          )
          dir.create(fileNames$teStandbyDir)
          TRUE
        }) %...>% {
          message("Complete Models pipeline completed")
        } %...!% {
          
          # ERROR
          state$error <- .$message
          message("Pipeline failed")
          
        }
      } else if(getMchStatus(fileNames) == 6) {
        logModalServer("non80", log_path = fileNames$te80MchLog, title = "MI module running...")
      } else if(getMchStatus(fileNames) == 7) {
        state$completed <- TRUE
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
        showStand    = TRUE,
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
        , fileName = reactive(fileNames$teNon80TmpLib)
        , genome = reactive(fileNames$teGenome)
        , fileNames = fileNames
        # , teStats = teList[grep(names(teList), pattern = "Complete|80Lib|80Tmp|Stand", value = TRUE)]
        , mchStatus = mchStatus
        , teLibs = teLibs
      )
    })
  })
  
}

