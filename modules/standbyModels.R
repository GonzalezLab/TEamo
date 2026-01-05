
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
          # , tableOutput(ns("teCurationStats"))
        )
      )
    )
  )
}


standbyModelsServer <- function(id, fileNames, teLibs, nCores, modal = TRUE) {
  moduleServer(id, function(input, output, session) {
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
        title = paste0("Removing 808080 models for ", fileNames$teCompleteModelsLib)
      ))
      restart_standby_models(fileNames, teLibs)
    })
    
    
    
  })
}