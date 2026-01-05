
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