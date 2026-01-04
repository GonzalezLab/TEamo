
automaticCurationUI <- function(id) {
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel = sidebarPanel(
          width = 4
          , fluidRow(
            column(6, numericInput(ns("teCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = ceiling(parallel::detectCores()/6), width = "80%"))
            , column(6, selectizeInput(ns("teBuscoLib"), label = "Busco library", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE)))
            , column(6, actionButton(ns("run"), label = "Run or load\nautomatic module"))
            , column(6, actionButton(ns("teBuscoAdd"), label = "Download BUSCO lib"))
            , column(4, offset = 2, actionButton(ns("teRestart"), label = "Restart Curation")) #this removes all curation folders
            , column(4, offset = 1, actionButton(ns("teReset"), label = "Restart MI")) #this undoes the manual inspection
          )
        )#end of sidebarPanel for automatic tabPanel
        , mainPanel = mainPanel(
          fluidRow(
            plotlyOutput(ns("libPlot"))
          )
        )#end of mainPanel for automatic tabPanle
      )#end of sidebarLayout for automatic tabpanel
      # , uiOutput(ns("manualInspection"))
    )
  )
}

automaticCurationBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}

automaticCurationServer <- function(id, fileNames, teLibs, params) {
  moduleServer(id, function(input, output, session){
    
    state <- automaticCurationBehaviour()
    
    
    output$libPlot <- renderPlotly({
      tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib))
    })
    
  })
}
