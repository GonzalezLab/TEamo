
#' Curation Module UI
#'
#' Renders a curation step panel containing pipeline controls (run, restart,
#' reset), a library composition plot, and an embedded manual inspection panel
#' that appears once the pipeline completes.
#'
#' @param id Character. Shiny module namespace ID.
#' @param showBusco Logical. Whether to show the BUSCO library selector and
#'   download button. Default is \code{FALSE}.
#' @param showRestart Logical. Whether to show the "Restart pipeline" button.
#'   Default is \code{TRUE}.
#' @param showReset Logical. Whether to show the "Restart MC" (manual curation
#'   only) button. Default is \code{FALSE}.
#' @param showFinish Logical. Whether to show the "Finish curation" button.
#'   Default is \code{FALSE}.
#' @param showAdvanced Logical. Whether to show advanced MCHelper parameters
#'   (SSR percentage, BEE nucleotides, BEE iterations). Default is \code{FALSE}.
#'
#' @return A \code{tagList} of UI elements.
curationUI <- function(
    id
    , showBusco = FALSE
    , showRestart = TRUE
    , showReset = FALSE
    , showFinish = FALSE
    , showAdvanced = FALSE
    , showSkip = FALSE
) {
    
    ns <- NS(id)
    
    tagList(
      fluidRow(
        sidebarLayout(
          sidebarPanel = sidebarPanel(
            width = 5
            , fluidRow(infoButtonUI(ns("mchInfo"), label = "Instructions"))
            , fluidRow(
              column(3, numericInput(ns("teCores"), label = "Number of cores", min = 1, max = parallel::detectCores(), value = ceiling(min(parallel::detectCores()/2, 10)), width = "80%"))
              , if(showBusco) column(5, selectizeInput(ns("teBuscoLib"), label = "Busco library", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE)))
              , br()
              , if(showBusco) column(3, actionButton(ns("teBuscoAdd"), label = "Add BUSCO library"))
              
              , if(showFinish) column(3, actionButton(ns("teFinish"), label = "Finish curation"))
            )
            , tags$label("Reference TE database")
            , verbatimTextOutput(ns("teMchDb"), placeholder = TRUE)
            , if(showAdvanced){
              fluidRow(
                column(3, numericInput(ns("sParam"), label = "% of max length SSR", value = 60, min = 0, max = 100))
                , column(3, numericInput(ns("eParam"), label = "# nucleotides (BEE)", value = 500, min = 1))
                , column(3, numericInput(ns("xParam"), label = "# iterations (BEE)", value = 16, min = 1))
              )
            }
            , fluidRow(
              column(3, actionButton(ns("run"), label = "Run pipeline", 
                                    title = "Run pipeline: Starts automatic MCHelper and manual inspection"))
              , column(3, offset = 0, actionButton(ns("teRestart"), label = "Restart pipeline",
                                                  title = "Restarts automatic MCHelper and manual inspection steps")) #this removes all curation folders
              , if (showReset) column(3, offset = 0, actionButton(ns("teReset"), label = "Restart MC",
                                                  title = "Restarts only manual curation (not automatic MCHelper)")) #this undoes the manual inspection
              , if (showSkip) column(3, offset = 0, actionButton(ns("teSkip"), label = "Skip step", title = "Skips the current step"))
            )
          )#end of sidebarPanel for automatic tabPanel
          , mainPanel = mainPanel(width = 7,
              column(12, plotlyOutput(ns("libPlot")))
          )#end of mainPanel for automatic tabPanle
        )#end of sidebarLayout for automatic tabpanel
        , uiOutput(ns("manualInspection"))
      )
    )
}


#' Curation Module Server
#'
#' Orchestrates a single curation pipeline step (automatic curation, kept-models
#' pipeline, or final library assembly) based on the module \code{id}. Handles
#' pipeline run, restart, and manual-inspection reset actions, monitors log files
#' via \code{logPanelServer}, and initialises the manual inspection server once
#' the pipeline step completes.
#'
#' @param id Character. Shiny module namespace ID. One of \code{"mchAuto"},
#'   \code{"mchManual"}, or \code{"mchFinal"} — determines which pipeline
#'   function is called on "Run".
#' @param selectedLibs Character. Regex pattern used to filter \code{teLibs}
#'   for the library composition plot.
#' @param fileNames A \code{reactiveValues} (or plain list) containing all
#'   pipeline file paths as populated by \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param params List of additional parameters (reserved for future use).
#' @param nCores Integer. Number of CPU cores.
#' @param mchStatus Reactive value holding the current pipeline status code.
#' @param showTrim Logical. Whether to show trim controls in the MI panel.
#' @param mchDb Character string. Path to the BLAST reference database.
#' @param showDiscard Logical. Whether to show the discard button in MI.
#' @param showSave Logical. Whether to show the save button in MI.
#' @param showNext Logical. Whether to show the "Next seq" button in MI.
#' @param showPrev Logical. Whether to show the "Previous seq" button in MI.
#' @param showProgress Logical. Whether to show the progress bar in MI.
#' @param showAnnotate Logical. Whether to show the re-classify button in MI.
#' @param modal Logical. Whether to show modal spinners during long steps.
#' @param md_path Optional character string. Path to a Markdown help file.
#' @param currentAssembly Optional reactive expression returning the currently
#'   selected assembly identifier.
#'
#' @return None. Called for side-effects.
curationServer <- function(
    id, selectedLibs, fileNames, teLibs, params, nCores, mchStatus, showTrim = TRUE
    , mchDb
    , showDiscard = TRUE, showSave = TRUE, showNext = FALSE, showPrev = FALSE
    , showProgress = TRUE
    , showAnnotate = FALSE, modal = TRUE, md_path = NULL
    , currentAssembly = NULL) {
  moduleServer(id, function(input, output, session){
    
    updateSelectizeInput(session, inputId = "teBuscoLib", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE))
    
    ns <- session$ns
    
    markdownInfoServer(
      id = "mchInfo",
      md_path = md_path,
      title = "Pipeline help"
    )
    
    fileNameTmp <- reactiveVal(NULL)
    
    ## ---- Outputs ----
    output$libPlot <- renderPlotly({
      teLibList <- reactiveValuesToList(teLibs)
      tePlotLib(teLibList = teLibList[grepl(names(teLibList), pattern = selectedLibs)], libType = "Final TE libraries to join") %>%
        plotly::config(
          modeBarButtonsToRemove = list(
            "zoom", "zoomIn", "zoomOut"
            , "select", "lasso2d"
            , "pan", "autoScale"
            , "hoverClosestCartesian", "hoverCompareCartesian"
          )
          , displaylogo = FALSE
        )
    })
    
    output$teMchDb <- renderText(mchDb)
    
    
    ###-
    # Add BUSCO lib----
    ###-
    
    observeEvent(input$teBuscoAdd, {
      showModal(
        modalDialog(
          title = paste("Download", busco_version, "library")
          , selectInput(ns("teBuscoFile"), "Available libraries:", choices = busco_datasets),
          # Button to execute the download action
          actionButton(ns("teDownloadBusco"), "Download BUSCO library")
          , shinyjs::hidden(
            tags$div(
              id = ns("buscoDownloadSpinner"),
              style = "text-align: center; padding: 10px;",
              tags$i(class = "fa fa-spinner fa-spin", style = "font-size: 24px; color: #3c8dbc;"),
              tags$p("Downloading BUSCO library, please wait...")
            )
          )
          , verbatimTextOutput(ns("teBuscoLog"))
          , footer = tagList(
            modalButton("Close") # Botn para cerrar el modal
          )
        )
      )
    })
    
    
    observeEvent(input$teDownloadBusco, {
      shinyjs::show("buscoDownloadSpinner")
      on.exit(shinyjs::hide("buscoDownloadSpinner"))
      
      libName <- input$teBuscoFile
      buscoLib <- file.path("data", "BUSCO_libs", paste0(libName, "_ALL.hmm"))
      
      # Download using busco CLI
      if(!file.exists(buscoLib)) {
        system2(
          "conda",
          args = c("run", "-n", "TEamo", "--no-capture-output", "busco", "--download", libName)
        )
        
        hmms <- Sys.glob(file.path("busco_downloads/lineages", libName, "hmms", "*.hmm"))
        if (!length(hmms)) stop("No BUSCO HMM files found for ", libName)
        dir.create(dirname(buscoLib), recursive = TRUE, showWarnings = FALSE)
        if (file.exists(buscoLib)) file.remove(buscoLib)
        file.create(buscoLib)
        file.append(buscoLib, hmms)
        # Clean intermediate files (?)
        updateSelectizeInput(session, inputId = "teBuscoLib", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE))
        buscoLog <- paste0(buscoLib, " downloaded and ready to be selected")
      } else {
        message("BUSCO lib already existing")
        buscoLog <- paste0(buscoLib, " already selectable, choose another one to download")
      }
      output$teBuscoLog <- renderText(buscoLog)
    })
    
    ###-
    # Skip Manual Inspection ----
    ###-
    
    observeEvent(input$teSkip, {
      showModal(
        confirmModal(
          type = "skip_pipeline", buttonId = "teSkip2yes", ns = ns
        )
      )
    })
    
    skip_fns <- list(
      mchIncomplete = skip_incomplete_MC
    )
    
    observeEvent(input$teSkip2yes, {
      fn <- skip_fns[[id]]
      req(fn)
      ok <- fn(fileNames, teLibs, modal, mchStatus)
      
      if (!isTRUE(ok)) return(NULL)
      removeModal()
      
      showModal(modalDialog(
        title = "Manual curation skipped",
        tags$p("This curation step was skipped. You can continue to the next step."),
        footer = modalButton("Close")
      ))
      
      mchStatus(getMchStatus(fileNames))
      logState(FALSE)
      pipeState(FALSE)
    })
    
    ###-
    # Restart pipeline ----
    ###-
    
    observeEvent(input$teRestart, {
      # Show clear confirmation dialog for pipeline restart using confirmModal
      showModal(confirmModal(type = "restart_pipeline", buttonId = "teRestart2yes", ns = ns))
    })
    
    restart_fns <- list(
      mchAuto       = restart_automatic_curation,
      mchManual   = restart_kept_models,
      mchIncomplete = restart_incomplete_curation,
      mchFinal      = restart_final_pipeline
    )
    
    observeEvent(input$teRestart2yes, {
      
      fn <- restart_fns[[id]]
      req(fn)
      
      ok <- fn(fileNames, teLibs, modal, mchStatus)
      if (!isTRUE(ok)) return(NULL)
      
      removeModal()  # Remove confirmation modal before showing success message
      showModal(modalDialog(
        title = "✓ Pipeline Restarted",
        "The pipeline has been successfully restarted. You can now run it again.",
        footer = modalButton("Close"),
        easyClose = TRUE
      ))
      
      mchStatus(getMchStatus(fileNames))
      logState(FALSE)
      pipeState(FALSE)
    })
    
    ###-
    # Restart Manual Inspection ----
    ###-
    
    reset_fns <- list(
      mchAuto = reset_automatic_MC
      , mchManual = reset_kept_MC
      , mchIncomplete = reset_incomplete_MC
    )
    
    observeEvent(input$teReset, {
      # Show clear confirmation dialog for MI restart using confirmModal
        showModal(confirmModal(type = "restart_mi", buttonId = "teReset2yes", ns = ns))
    })
    
    # Handle MI restart confirmation
    observeEvent(input$teReset2yes, {
      cat("Removing MI ----\n")
      fn <- reset_fns[[id]]
      req(fn)
      
      ok <- fn(fileNames, teLibs, modal, mchStatus)
      if (!isTRUE(ok)) return(NULL)
      removeModal()
      
      showModal(modalDialog(
        title = "✓ Manual Inspection Restarted",
        paste0("Manual inspection has been restarted for ", id),
        footer = modalButton("Close"),
        easyClose = TRUE
      ))
      mchStatus(getMchStatus(fileNames))
      cat("Module", id, ": Assembly changed, resetting pipeState\n")
      
      # Restart MI server
      logState(FALSE)
      pipeState(FALSE) # hides the UI output
      miServerInitialized(FALSE)  # Reset so MI server can be reinitialized for new assembly
      loadLibs(fileNames, teLibs) #re-load libraries in the app
      # nullifyOutput(outIds = c("teConsDivergence", "teConsCoverage", "teConsSelf", "teConsStructure"), output) #might be improved by a grep function over the output object, but I am not sure which kind of object is output
    })
    
    ###-
    # Run pipeline ----
    ###-
    
    logState <- reactiveVal(NULL)
    pipeState <- reactiveVal(FALSE)
    pipelineAssembly <- reactiveVal(NULL)  # Track which assembly the pipeline was started for
    miServerInitialized <- reactiveVal(FALSE)  # Track if manual inspection server has been initialized
    
    # Observer to reset pipeState when assembly changes
    observe({
      if (!is.null(currentAssembly)) {
        # Trigger when currentAssembly changes
        assemblyValue <- currentAssembly()
        
        # If we had a pipeline running for a different assembly, reset state
        if (!is.null(pipelineAssembly()) && !is.null(assemblyValue)) {
          if (pipelineAssembly() != assemblyValue) {
            cat("Module", id, ": Assembly changed, resetting pipeState\n")
            pipeState(FALSE)
            pipelineAssembly(NULL)
            miServerInitialized(FALSE)  # Reset so MI server can be reinitialized for new assembly
          }
        }
      }
    })
    
    # Value to control the automatic curation
    mchAutoControl <- reactiveVal(FALSE)
    
    observeEvent(input$runMCHAuto, {
      removeModal()
      message("Using ", input$teBuscoLib, " BUSCO library")
      emptyBusco <- input$teBuscoLib == "" # will be TRUE if the busco lib is empty
      if(emptyBusco) {
        showModal(modalDialog(
          title = "Please select a busco library"
          , easyClose = TRUE
          , footer = modalButton(label = "Close")
        ))
      }
      req(!emptyBusco)
      run_MCH_automatic(
        fileNames, buscoLib = paste0("./data/BUSCO_libs/", input$teBuscoLib)
        , cores = input$teCores, mchDb = mchDb
        , sParam = input$sParam
        , eParam = input$eParam
        , xParam = input$xParam
      )
      dummyState <- reactiveVal(FALSE)
      # Set to
      mchAutoControl(TRUE)
    })
    
    observeEvent(input$skipMCHAuto, {
      message("Automatic curation skipped")
      removeModal()
      # Create fake automchlog
      writeLines("Automatic curation skipped", con = fileNames$teAutoMchLog)
      # Set the clean library as the curated one
      dir.create(fileNames$teAutoDir)
      file.copy(from = fileNames$teCleanLib, to = fileNames$teAutoCuratedLib)
      # Run complete/incomplete script
      system2("conda"
              , args = c("run -n TEamo --no-capture-output python3"
      , "scripts/complete_incomplete.py"
      , "-i", fileNames$teAutoCuratedLib
      , "-o", fileNames$teCompIncompDir
      , "-t", input$teCores, ">", fileNames$teComIncompLog
      , "&& mkdir -p", fileNames$teCompleteKeptDir, fileNames$teIncompleteDir
      , "&& cp", fileNames$teIncompleteLib, fileNames$teIncompleteKeptLib #make a copy for better app file organization
      , "&& cp", fileNames$teCompleteLib, fileNames$teCompleteDir #this copy is for the progress bar to work
      , "&& cp", fileNames$teCompleteLib, fileNames$teCompleteTmpLib
      ))
      run_MCH_MI(
        libPath = fileNames$teCompleteLib
        , genome = fileNames$teGenome
        , outDir = fileNames$teCompleteMiDir
        , cores = input$teCores
        , logFile = fileNames$teCompleteMiLog
        , dbFile = mchDb
        , tmpLib = fileNames$teCompleteTmpLib
        , non80Lib = fileNames$teCompleteLib
      )
      mchAutoControl(TRUE)
    })
    
    observeEvent(input$run, {
      pressedStatus <- getMchStatus(fileNames)
      
      # Capture the current assembly when starting the pipeline
      if (!is.null(currentAssembly)) {
        pipelineAssembly(currentAssembly())
        cat("Starting pipeline for assembly:", currentAssembly(), "\n")
      }
      
      if(id == "mchAuto") {
        # if(!dir.exists(fileNames$teKeptDir)) dir.create(fileNames$teKeptDir)
        validate_raw_lib(fileNames, teLibs)
        # Check if the automatic curation is already ran
        if (pressedStatus == 2) {# if automatic curation has been run
          showModal(modalDialog(
            title = "Run automatic curation??"
            , tagList(
              tags$strong("Run MCHelper if the raw library contains many
                                 unclassified consensus. It will consume more time")
              , p("Skip MCHelper if the input library has already been
                         curated by other tools.")
            )
            , footer = tagList(
              actionButton(
                inputId = ns("runMCHAuto")
                , label = "Run MCHelper"
                , title = "Runs automatic curation by MCHelper"
              )
              , actionButton(
                inputId = ns("skipMCHAuto")
                , label = "Skip MCHelper"
                , title = "Prepares for manual curation and skips automatic curation"
              )
            )
            , easyClose = TRUE
          ))
        } else {
          mchAutoControl(TRUE)
        }
        observeEvent(mchAutoControl(), {
          req(mchAutoControl())
          # Set the name of the temporary file to load MI
          logPanelServer(
            "mchAutoMi", log_path = fileNames$teCompleteMiLog
            , title = "Log of MI for Complete seqs"
            , finished_token = "Consensus were extended successfully!"
            , trigger = logState
          )
          fileNameTmp(fileNames$teCompleteTmpLib)
        })
      }
      if(id == "mchManual") {
        run_808080_pipeline(
          teLib = fileNames$teCompleteKeptLib
          , fileNames = fileNames
          , teLibs = teLibs
          , cores = nCores
          , dbFile = mchDb
          , blastFile = fileNames$teComplete80Blast
          , blastLog = fileNames$teComplete80BlastLog
          , assignLog = fileNames$teComplete80AssignLog
          , non80Lib = fileNames$teCompleteNon80Lib
          , tmpLib = fileNames$teCompleteNon80TmpLib
          , miDir = fileNames$teCompleteNon80OutDir
          , mchLog = fileNames$teCompleteNon80MchLog
          , modal = modal
        )
        logPanelServer(
          "complete", log_path = fileNames$teCompleteNon80MchLog
          , title = "Log of MI for Complete non 80 80 80 models"
          , finished_token = "Consensus were extended successfully!"
          , trigger = logState
        )
        fileNameTmp(fileNames$teCompleteNon80TmpLib)
      }
      
      if(id == "mchIncomplete") {
        
        # Extend database with curated models
        getTemporalDb(
          inputDB = fileNames$teMchDb
          , outputDB = mchDb
          , teLib = fileNames$teCompleteNon80RecovLib
        )
        
        # Run the pipeline
        
        run_808080_pipeline(
          teLib = fileNames$teIncompleteKeptLib
          , fileNames = fileNames
          , teLibs = teLibs
          , cores = nCores
          , dbFile = mchDb
          , blastFile = fileNames$teIncomplete80Blast
          , blastLog = fileNames$teIncomplete80BlastLog
          , assignLog = fileNames$teIncomplete80AssignLog
          , non80Lib = fileNames$teIncompleteNon80Lib
          , tmpLib = fileNames$teIncompleteNon80TmpLib
          , miDir = fileNames$teIncompleteNon80OutDir
          , mchLog = fileNames$teIncompleteNon80MchLog
          , modal = modal
        )
        logPanelServer(
          "incomplete", log_path = fileNames$teIncompleteNon80MchLog
          , title = "Log of MI for Incomplete non 80 80 80 models"
          , finished_token = "Consensus were extended successfully!"
          , trigger = logState
        )
        fileNameTmp(fileNames$teIncompleteNon80TmpLib)
      }
      
      if(id == "mchFinal"){
        run_final_pipeline(fileNames, nCores = nCores, modal = modal, dbFile = mchDb)
        logPanelServer(
          "final", log_path = fileNames$teFinalMchLog
          , title = "Log of MI for Final step"
          , finished_token = "Consensus were extended successfully!"
          , trigger = logState
        )
        fileNameTmp(fileNames$teFinalNR)
      }
      
      # Update mchStatus upon each click on run
      mchStatus(getMchStatus(fileNames))
    })
    
    observeEvent(logState(), {
      req(logState())
      # Check if assembly has changed since pipeline started
      if (!is.null(currentAssembly) && !is.null(pipelineAssembly())) {
        if (is.null(currentAssembly()) || currentAssembly() != pipelineAssembly()) {
          cat("Pipeline finished for assembly (", pipelineAssembly(), 
              ") but current assembly is (", currentAssembly(), "). Ignoring.\n")
          return()
        }
      }
      
      loadLibs(fileNames, teLibs) #load libraries when MI is ready
      pipeState(TRUE)
    }, once = FALSE)
    
    ###-
    # MI module ----
    ###-
    output$manualInspection <- renderUI({
      req(pipeState())
      
      # Use assembly-specific namespace to ensure clean separation
      inspectionId <- if (!is.null(currentAssembly) && !is.null(currentAssembly())) {
        paste0("inspection-", gsub("/", "-", currentAssembly()))
      } else {
        "inspection"
      }
      
      manualInspectionUI(
        session$ns(inspectionId),
        showTrim     = showTrim,
        showDiscard  = showDiscard,
        showSave = showSave
        , showNext = showNext
        , showPrev = showPrev
        , showAnnotate = showAnnotate
        , showProgress = showProgress
      )
    })
    
    
    ###-
    # MI server ----
    ###-
    
    observeEvent(pipeState(), {
      req(pipeState())
      
      # Use assembly-specific ID to ensure each assembly gets its own server instance
      inspectionId <- if (!is.null(currentAssembly) && !is.null(currentAssembly())) {
        paste0("inspection-", gsub("/", "-", currentAssembly()))
      } else {
        "inspection"
      }
      
      # Only initialize manual inspection server once per assembly
      if (!miServerInitialized()) {
        # teList <- reactiveValuesToList(teLibs)
        manualInspectionServer(
          id = inspectionId
          , fileName = fileNameTmp
          , genome = reactive(fileNames$teGenome)
          , fileNames = fileNames
          , mchStatus = mchStatus
          , teLibs = teLibs
          , md_path = "docs/appManual/manualInspectionHelp.md"
        )
        miServerInitialized(TRUE)
      }
    }, ignoreInit = TRUE)
    
    ###-
    ## Finish and add curated TE lib to DB----
    ###-
    
    observeEvent(input$teFinish, {
      addLibToDbServer("addLib", fileNames, teLibs, mchStatus = mchStatus)
    })
    
  }) # End of moduleServer
}
