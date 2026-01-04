
automaticCurationUI <- function(id) {
  
  ns <- NS(id)
  
  tagList(
    fluidRow(
      sidebarLayout(
        sidebarPanel = sidebarPanel(
          width = 4
          , fluidRow(
            column(6, numericInput(ns("teCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = ceiling(min(parallel::detectCores()/2, 10)), width = "80%"))
            , column(6, selectizeInput(ns("teBuscoLib"), label = "Busco library", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE)))
            , column(6, actionButton(ns("run"), label = "Run Automatic Curation"))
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
      , uiOutput(ns("manualInspection"))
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
    ns <- session$ns
    
    state <- automaticCurationBehaviour()
    
    
    output$libPlot <- renderPlotly({
      tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib))
    })
    
    #############-
    # Restart Automatic curation ----
    #############-
    
    observeEvent(input$teRestart, {
      observeEvent(input$teRestart, {
        showModal(modalDialog(
          title = "Are you sure you want to remove Automatic curation from MCHelper?"
          , actionButton(ns("teRestart2yes"), "Yes, restart")
          , modalButton("No, cancel") # Botn para cerrar el modal
          , footer = NULL
        ))
      })
    })
    
    observeEvent(input$teRestart2yes, {
      cat("Removing MCHelper automatic curation for ", fileNames$teAutoCuratedLib, "----\n")
      showModal(modalDialog(
        title = paste0("Restarting MCHelper pipeline for ", fileNames$teAutoCuratedLib)
      ))
      restart_automatic_curation(fileNames, teLibs)
      nullifyOutput(outIds = c("teConsDivergence", "teConsCoverage", "teConsSelf", "teConsStructure"), output) #might be improved by a grep function over the output object, but I am not sure which kind of object is output
    })
    
    #############-
    # Restart Manual Inspection ----
    #############-
    
    observeEvent(input$teReset, {
      cat("Removing MI automatic classified models for", fileNames$teAutoCuratedLib, "----\n")
      showModal(modalDialog(
        title = paste0("Removing MI automatic classified models for ", fileNames$teAutoCuratedLib)
      ))
      reset_manual_inspection(fileNames, teLibs)
      nullifyOutput(outIds = c("teConsDivergence", "teConsCoverage", "teConsSelf", "teConsStructure"), output) #might be improved by a grep function over the output object, but I am not sure which kind of object is output
    })
    
    #############-
    # Add BUSCO lib----
    #############-
    
    
    observeEvent(input$teBuscoAdd, {
      buscoFiles <- teBuscoLibs()
      showModal(
        modalDialog(
          title = "Download BUSCO lib",
          
          textInput(inputId = ns("teBuscoUrl"), label = "BUSCO url", placeholder = "https://busco-data.ezlab.org/v5/data/lineages/")
          # req(input$teBuscoUrl)
          # Elemento interactivo para seleccionar archivo
          # , buscoFiles <- teBuscoLibs(input$teBuscoUrl)
          , selectInput(ns("teBuscoFile"), "Archivos disponibles:", choices = buscoFiles),
          
          # Botn para ejecutar accin
          actionButton(ns("teDownloadBusco"), "Download BUSCO lib")
          
          , verbatimTextOutput(ns("teBuscoLog"))
          
          , footer = tagList(
            modalButton("Close") # Botn para cerrar el modal
          )
        )
      )
    })
    
    observeEvent(input$teDownloadBusco, {
      libName <- input$teBuscoFile %>% strsplit(".", fixed = TRUE) %>% unlist() %>% head(1)
      buscoLib <- paste0(libName, "_ALL.hmm")
      if(!file.exists(buscoLib)){
        dir.create("data/BUSCO_libs")
        cat("BUSCO library for nematode not found, downloading version 10 ----\n")
        system(paste0(
          "wget https://busco-data.ezlab.org/v5/data/lineages/", input$teBuscoFile
          , " -O - > data/BUSCO_libs/", input$teBuscoFile
          , " && cd data/BUSCO_libs && tar xzf ", input$teBuscoFile)
        )
        system(paste0("cat data/BUSCO_libs/", libName, "/hmms/*.hmm > data/BUSCO_libs/", buscoLib))
        cat("Cleanning intermediate files ----\n")
        system(paste0("rm -rd data/BUSCO_libs/", input$teBuscoFile,  " data/BUSCO_libs/", libName))
        updateSelectizeInput(session, inputId = "teBuscoLib", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE))
        buscoLog <- paste0(buscoLib, " downloaded and ready to be selected")
      }else{cat("BUSCO lib already existing")
        buscoLog <- paste0(buscoLib, " already selectable, choose another one to download"())}
      output$teBuscoLog <- renderText({buscoLog})
    })
    
    ## ---- Run Pipeline ----
    observeEvent(input$run, {
      
      req(!state$running)
      
      message("Running Automatic curation pipeline")
      
      state$running <- TRUE
      state$error <- NULL
      run_MCH_automatic(
        libPath = fileNames$teCleanLib
        , genome = fileNames$teGenome
        , outDir = fileNames$teAutoDir
        , cores = params$cores #input$teAutoCores
        , logFile = fileNames$teAutoMchLog
        , buscoLib = paste0("./data/BUSCO_libs/", input$teBuscoLib)
      )
      
      tryCatch({
        validate_raw_lib(fileNames, teLibs)
        run_automatic_curation_pipeline(
          fileNames = fileNames,
          teLibs    = teLibs,
          buscoLib = paste0("./data/BUSCO_libs/", input$teBuscoLib),
          params    = list(cores = input$teCores)
        )
        state$completed <- TRUE
      }, error = function(e) {
        state$error <- e$message
      })
      
      state$running <- FALSE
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
        , fileName = reactive(fileNames$teAutoCuratedTmpLib) #it can also be fileNames$teAutoCuratedLib, but temporal is easier for development
        , genome = reactive(fileNames$teGenome)
        # , teStats = teList[grep(names(teList), pattern = "Complete|80Lib|80Tmp|Stand", value = TRUE)]
      )
    })
    
  })
}
