
repeatModellingUI <- function(id) {
  
}

repeatModellingServer <- function(id, fileNames, masterTable, selectedRow, modal = TRUE) {
  moduleServer(id, function(input, output, session){
    ns <- NS(id)
    showModal(modalDialog(
      title = "Select the tools for repeat modelling"
      , tagList(
        numericInput(ns("nCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = min(10, ceiling(parallel::detectCores()/2)))
        , tags$div(
          tags$label(tags$span("Mandatory tools"))
          , br()
          , tags$input(
            type = "checkbox"
            , checked = TRUE
            , disabled = TRUE
          )
          , tags$a("RepeatModeler2 from Dfam consorptium. Mandatory for a broad repetitive elements library", href = "https://www.pnas.org/doi/10.1073/pnas.1921046117", target = "_blank")
        )
        , checkboxGroupInput(
          inputId = ns("repeatTools"), label = "Optional repeat modeller tools"
          , choiceValues = list(
            "Heliano"
          )
          , choiceNames = list(
            tags$a("Heliano for helitron-like enrichment", href = "https://doi.org/10.1093/nar/gkae679", target = "_blank")
          )
          , selected = c("RM2", "Heliano")
        )
      )
      , footer = tagList(
        actionButton(ns("repRun"), label = "Run")
        , modalButton("Cancel")
      )
    ))
    observeEvent(input$repRun, {
      message("Executing repeat modelling")
      #Remove the modal
      removeModal()
      dir.create(fileNames$rm2Dir, recursive = TRUE)
      selectedTools <- c(
        "RM2" #fixed as it is fixed also in the UI
        , input$repeatTools
      )
      # run_repeat_modeling(fileNames, nCores = nCores(), modal = TRUE)
      
      if("Heliano" %in% selectedTools) {
        run_heliano(
          teGenome = fileNames$teGenome
          , outDir = fileNames$helOutDir
          , nCores = input$nCores
          , modal = modal
        )
      }
      
      if("RM2" %in% selectedTools) {
        strain <- fileNames$teGenome %>% parsePath(position = 4)
        create_db(
          teGenome = fileNames$teGenome
          , outDir = fileNames$rm2Dir
          , strain = strain
          , modal = modal
        )
        # print(strain)
        rm2Log <- paste0(fileNames$rm2Dir, "/", strain, "-rmod.log")
        run_RM2(
          outDir = fileNames$rm2Dir
          , strain = strain
          , nCores = input$nCores
          , modal = modal
          , logFile = rm2Log
        )
      }
      
    })
  })#end of moduleServer
} #end of server function
