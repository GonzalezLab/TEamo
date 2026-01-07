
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

automaticCurationBehaviour <- function() {
  reactiveValues(
    running   = FALSE,
    completed = FALSE,
    error     = NULL
  )
}

automaticCurationServer <- function(id, fileNames, teLibs, params, nCores, mchStatus) {
  moduleServer(id, function(input, output, session){
    observeEvent(input$teCores, {
      nCores(input$teCores)
    })
    
    ns <- session$ns
    
    state <- automaticCurationBehaviour()
    
    ## ---- Outputs ----
    output$libPlot <- renderPlotly({
      teLibList <- reactiveValuesToList(teLibs)
      tePlotLib(teLibList = teLibList[grepl(teLibList, pattern = "Repeat|Clean|Curated|Complete|Incomplete")])
    })
    
    output$teStats <- renderTable({
      teList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teList[grep(names(teList), pattern = "Repeat|Clean|Curated|Complete|IncompleteModels", value = TRUE)])
    }, rownames = TRUE)
    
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
      mchStatus(getMchStatus(fileNames))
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
      mchStatus(getMchStatus(fileNames))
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
      if(getMchStatus(fileNames) == 0) {
        message("Launching pipeline")
        
        cores <- input$teCores
        buscoLib <- input$teBuscoLib
        future({
          validate_raw_lib(fileNames, teLibs)
          
          run_MCH_automatic(fileNames, buscoLib = paste0("./data/BUSCO_libs/", buscoLib), cores = cores)
          
          TRUE
        }) %...>% {
          
          message("Pipeline sent to background")
          
        } %...!% {
          
          # ERROR
          state$error <- .$message
          message("Pipeline failed")
          
        }
      } else if(getMchStatus(fileNames) == 1) {
        logModalServer("mchAuto", log_path = fileNames$teAutoMchLog, title = "Automatic curation running...")
      } else if(getMchStatus(fileNames) == 2) {
        logModalServer("mchAuto", log_path = fileNames$teAutoMiLog, title = "MI module running...")
      } else if(getMchStatus(fileNames) == 3) {
        file.copy(fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib, overwrite = TRUE)
        dir.create(fileNames$teCompleteDir)
        dir.create(fileNames$teIncompleteOutDir)
        message("Pipeline completed successfully")
        state$completed <- TRUE
      } else if(getMchStatus(fileNames) == 4) {
        file.copy(fileNames$teAutoCuratedLib, fileNames$teAutoCuratedTmpLib) #no overwrite to prevent MI restart
        message("Pipeline completed successfully")
        dir.create(fileNames$teCompleteDir)
        dir.create(fileNames$teIncompleteOutDir)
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
        , fileNames = fileNames
        , mchStatus = mchStatus
        , teLibs = teLibs
      )
    })
  })
}
