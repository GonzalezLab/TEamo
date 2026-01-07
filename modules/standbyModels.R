
standbyModelsUI <- function(id) {
  
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel(
          width = 4,
          
          h5("Standby models"),
          
          verbatimTextOutput(ns("inputLib"), placeholder = TRUE),
          
          fluidRow(
            column(6,
                   actionButton(ns("run"), "Run Standby\npipeline")
            ),
            column(6,
                   actionButton(ns("restart"), "Restart")
            )
          ),
          
          verbatimTextOutput(ns("teMchDb")),
          hr(),
          textOutput(ns("status"))
        ),
        
        mainPanel(
          plotlyOutput(ns("libPlot"))
        )
      )
    )
  )
}

standbyModelsBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}

standbyModelsServer <- function(id, fileNames, teLibs, nCores, modal = TRUE, mchStatus) {
  moduleServer(id, function(input, output, session) {
    
    state <- standbyModelsBehaviour()
    
    ## ---- Outputs ----
    output$inputLib <- renderText({
      fileNames$teStandbyLib
    })
    
    output$libPlot <- renderPlotly({
      tePlotLib(list(
        teLibs$teStandbyLib
        , teLibs$te70Lib
        , teLibs$te70FiltLib
      ))
    })
    
    ## ---- Restart Manual curation ----
    observeEvent(input$restart, {
      state$running   <- FALSE
      state$completed <- FALSE
      state$error     <- NULL
      showModal(modalDialog(
        title = paste0("Restarting standby pipeline")
      ))
      restart_standby_models(fileNames, teLibs)
      mchStatus(getMchStatus(fileNames))
    })
    
    ## Run pipeline ----
    
    observeEvent(input$run, {
      if(getMchStatus(fileNames) == 8) {
        future({
          run_standby_pipeline(
            fileNames
            , nCores = nCores
            , modal = TRUE
          )
          TRUE
        }) %...>% {
          message("Standby Models pipeline completed")
          showModal(modalDialog(
            title = "Standby models analyzed"
            , tags$p("You can analyze incomplete library")
            , footer = modalButton("Close")
            , easyClose = TRUE
          ))
          ######-
          #### Update curation step ----
          ######-
          mchStatus(getMchStatus(fileNames))
          teLibs <- loadLibs(fileNames, teLibs)
        } %...!% {
          
          # ERROR
          state$error <- .$message
          message("Pipeline failed")
          
        }
      }
    })
    
    
    
  })
}