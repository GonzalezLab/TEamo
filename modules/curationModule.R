
curationUI <- function(
    id
    , showBusco = FALSE
    , showRestart = TRUE
    , showReset = FALSE
    , showFinish = FALSE
) {
    
    ns <- NS(id)
    
    tagList(
      fluidRow(
        sidebarLayout(
          sidebarPanel = sidebarPanel(
            width = 4
            , fluidRow(
              column(3, numericInput(ns("teCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = ceiling(min(parallel::detectCores()/2, 10)), width = "80%"))
              , if(showBusco){
                column(6, selectizeInput(ns("teBuscoLib"), label = "Busco library", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE)))
                column(3, actionButton(ns("teBuscoAdd"), label = "Download BUSCO lib"))
              }
              , if(showFinish) column(3, actionButton(ns("teFinish"), label = "Finish curation"))
            )
            , fluidRow(
              column(3, actionButton(ns("run"), label = "Run pipeline"))
              , column(3, offset = 1, actionButton(ns("teRestart"), label = "Restart pipeline")) #this removes all curation folders
              , column(3, offset = 1, actionButton(ns("teReset"), label = "Restart MI")) #this undoes the manual inspection
            )
            , tableOutput(ns("teStats"))
          )#end of sidebarPanel for automatic tabPanel
          , mainPanel = mainPanel(
            fluidRow(
              plotlyOutput(ns("libPlot"))
            )
          )#end of mainPanel for automatic tabPanle
        )#end of sidebarLayout for automatic tabpanel
        , uiOutput(ns("manualInspection"))
      )
    )
}

curationServer <- function(id, selectedLibs, fileNames, teLibs, params, nCores, mchStatus, showTrim = TRUE, showDiscard = TRUE, showSave = TRUE, showNext = FALSE, showPrev = FALSE, showAnnotate = FALSE, showStand = FALSE) {
  moduleServer(id, function(input, output, session){
    
    ns <- session$ns
    
    fileNameTmp <- reactiveVal(NULL)
    
    ## ---- Outputs ----
    output$libPlot <- renderPlotly({
      teLibList <- reactiveValuesToList(teLibs)
      tePlotLib(teLibList = teLibList[grepl(names(teLibList), pattern = selectedLibs)], libType = "Final TE libraries to join")
    })
    
    output$teStats <- renderTable({
      teLibList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teLibList[grepl(names(teLibList), pattern = selectedLibs)])
    }, rownames = TRUE)
    
    #############-
    # Restart Automatic curation ----
    #############-
    
    observeEvent(input$teRestart, {
      observeEvent(input$teRestart, {
        showModal(modalDialog(
          title = "Are you sure you want to restart full pipeline?"
          , actionButton(ns("teRestart2yes"), "Yes, restart")
          , modalButton("No, cancel") # Botn para cerrar el modal
          , footer = NULL
        ))
      })
    })
    
    observeEvent(input$teRestart2yes, {
      
      if(getMchStatus(fileNames) >= 10) {
        cat("Removing Final pipeline ----\n")
        showModal(modalDialog(
          title = paste0("Restarting Final pipeline")
        ))
        restart_final_pipeline(fileNames, teLibs)
      }
      mchStatus(getMchStatus(fileNames))
      pipeState(FALSE)
      # nullifyOutput(outIds = c("teConsDivergence", "teConsCoverage", "teConsSelf", "teConsStructure"), output) #might be improved by a grep function over the output object, but I am not sure which kind of object is output
    })
    
    logState <- reactiveVal(NULL)
    pipeState <- reactiveVal(FALSE)
    observeEvent(input$run, {
      
      if(getMchStatus(fileNames) == 10){
        run_final_pipeline(fileNames, nCores = nCores)
        logState(logPanelServer("final", log_path = fileNames$teFinalMchLog, title = "Prueba"))
        fileNameTmp(fileNames$teFinalNR)
      }
    })
    
    observeEvent(logState(), {
      req(logState())
      
      observeEvent(logState()$finished(), {
        req(logState()$finished())
        pipeState(TRUE)
      }, once = TRUE)
      
    }, once = FALSE)
    
    #############-
    # MI module ----
    #############-
    output$manualInspection <- renderUI({
      req(pipeState())
      
      manualInspectionUI(
        session$ns("inspection"),
        showTrim     = showTrim,
        showDiscard  = showDiscard,
        showStand    = showStand,
        showSave = showSave
        , showNext = showNext
        , showPrev = showPrev
      )
    })
    
    
    #############-
    # MI server ----
    #############-
    
    observeEvent(pipeState(), {
      req(pipeState())
      # teList <- reactiveValuesToList(teLibs)
      manualInspectionServer(
        id = "inspection"
        , fileName = fileNameTmp
        , genome = reactive(fileNames$teGenome)
        , fileNames = fileNames
        , mchStatus = mchStatus
        , teLibs = teLibs
      )
    })
    
  }) # End of moduleServer
}
