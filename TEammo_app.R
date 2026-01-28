# setwd("~/6_TransposableElements/TEammo/")
source("TEammo_functions.R")
invisible(
  lapply(
    list.files("R", pattern = "\\.R$", full.names = TRUE),
    source
  )
)
invisible(
  lapply(
    list.files("modules", pattern = "\\.R$", full.names = TRUE),
    source
  )
)

# if(!require("BiocManager", character.only = T)) install.packages("BiocManager")
pkgs.list <- readLines("r-requirements.txt")

for (i in 1:length(pkgs.list)){
  if(!require(pkgs.list[i], character.only = T)){
    # BiocManager::install(pkgs.list[i], Ncpus = ceiling(parallel::detectCores()/1.7))
    require(pkgs.list[i], character.only = TRUE)
  }else{require(pkgs.list[1],character.only = TRUE)}
}

options(shiny.maxRequestSize = 100*1024^2) # 100 MB, change according to genome sizes to upload
teClassification <- read.table("orozco_classification-2024_mchelper.csv", sep = ";", header = TRUE)
teClassification <- teClassification %>%
  mutate(AppName = paste(Class, Order, Superfamily, sep ="/") %>% sub("/$", "", .) %>% sub("/$", "", .))
teClassification <- rbind(
  teClassification
  , c("", "Unclassified", "", "Unclassified")
)

#check nematoda BUSCO libs
if(!file.exists("data/BUSCO_libs/diptera_odb12_ALL.hmm")){
  dir.create("data/BUSCO_libs")
  cat("BUSCO library for nematode not found, downloading version 10 ----\n")
  system("wget https://busco-data.ezlab.org/v5/data/lineages/diptera_odb12.2025-07-01.tar.gz -O - > data/BUSCO_libs/diptera_odb12.2025-07-01.tar.gz && cd data/BUSCO_libs && tar xzf diptera_odb12.2025-07-01.tar.gz")
  system("cat data/BUSCO_libs/diptera_odb12/hmms/*.hmm > data/BUSCO_libs/diptera_odb12_ALL.hmm")
  cat("Cleanning intermediate files ----\n")
  system("rm -rd data/BUSCO_libs/*.tar.gz data/BUSCO_libs/diptera_odb12")
}else{cat("Nematode busco lib already existing")}

#check for MCHelper databases ----
if(!file.exists("mchelper-ats/db/allDatabases.clustered_rename.fa")){
  cat("Adding MCHelper databases ----\n")
  system("unzip -d mchelper-ats/db/ 'mchelper-ats/db/*.zip'")
  system("conda run -n TEammo --no-capture-output makeblastdb -in mchelper-ats/db/allDatabases.clustered_rename.fa -dbtype nucl")
  cat("MCHelper databases created (only shown first time executed) ----\n")
}else{cat("MCHelper databases already exist ----\n")}

#adding Repet databases
if(!file.exists("mchelper-ats/db/Pfam35.0.hmm")){
  system("wget https://urgi.versailles.inrae.fr/download/repet/profiles/ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("tar xvf ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("mv ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm mchelper-ats/db/Pfam35.0.hmm")
  system("rm ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
}else{cat("Pfam database already existing ----\n")}

#unzipping library for cross_match
if(!file.exists("Curation_toolkit/fastalib_Repbase_JS.fasta")){
  cat("fastalib_Repbase_JS.fasta library not found, checking if gzipped file is present....\n")
  if(file.exists("Curation_toolkit/fastalib_Repbase_JS.fasta.gz")) {
    system("gunzip Curation_toolkit/fastalib_Repbase_JS.fasta.gz")
    cat("fastalib for curation toolkit cross_match created....\n")
  } else{
    stop("Please check TEammo installation, Curation_toolkit not found.")
  }
}


FL_thresh <- 0.9 #set by default by TE-Aid, MCHelper states it at 0.94, optimum would be to take the input of MCHelper
os <- 400 #min ORF length
mchelper_ui <- dashboardPage(
  title = "TEammo", skin = "yellow"
  , dashboardHeader(title = span(tagList(icon("yammer", lib = "font-awesome"),"TEammo")))
  , dashboardSidebar(
    sidebarMenu(
      id = "appSidebar"
      # menuItem("Genome assembly", tabName = "teGenomeAssembly", badgeColor = "red", badgeLabel = "dev"),
      , menuItem("Repeat modelling", tabName = "teRepeatModelling", badgeColor = "red", badgeLabel = "dev")
      , menuItem("MCHelper", tabName = "teMchelper", selected = TRUE)
    )
  )# end dashboardSidebar
  , dashboardBody(
    # add_busy_spinner(spin = "fading-circle", position = "full-page")
    shinyjs::useShinyjs()
    , tabItems(
      # tabItem(tabName = "teGenomeAssembly"
      #         , h1("Space to assemble genomes, either uploading self-generated data (long reads) or by SRA ids")
      #         # #############-
      #         # ## Genome assemby Input UI----
      #         # #############-
      #         , tabsetPanel(
      #           tabPanel(
      #             title = "SRA ID"
      #           ) #end of tabPanel for SRA ID
      #           , tabPanel(
      #             title = "Upload data"
      #           )
      #         ) #end of tabsetPanel for teGenomeAssembly
      # ),# end of tabItem for teGenomeAssembly
      tabItem(tabName = "teRepeatModelling"
              , h1("Space to run either RM2 or any other repeat modeller")
              , DTOutput("genomeData")
              , fileUploadUI("genome_upload")
      ) # end of tabItem for teRepeatModelling
      , tabItem(
        tabName = "teMchelper"
        , tabsetPanel(
          id = "mchTabs"
          # #############-
          # ## MCHelper Input UI----
          # #############-
          , tabPanel(
            title = "Input data", value = "mchInput"
            , DTOutput("teData")
            , br()
            , fileUploadUI("rawLib", showLib = TRUE)
          )
          
          
          # #############-
          # ## MCHelper curated UI----
          # #############-
          , tabPanel(
            title = "Automatic curation", value = "01234"
            # , h1("You have to run automatic module to start with annotation")
            , curationUI(
              id = "mchAuto"
              , showBusco = TRUE
              , showFinish = FALSE
              , showRestart = TRUE
              , showReset = TRUE
              , showAdvanced = TRUE
            )
          ) #end tabPanel for Curated UI
          
          
          # #############-
          # ## Complete models UI----
          # #############-
          , tabPanel(
            title = "Complete models", value = "567"
            , curationUI(
              id = "mchComplete"
              , showBusco = FALSE
              , showFinish = FALSE
              , showRestart = TRUE
              , showReset = TRUE
            )
          )# end of tabPanel for 80-80-80
          
          
          # #############-
          # ## StandBy models UI----
          # #############-
          , tabPanel(
            title = "StandBy models", value = "8"
            , curationUI(
              id = "mchStandby"
              , showBusco = FALSE
              , showFinish = FALSE
              , showRestart = TRUE
              , showReset = FALSE
            )
          )
          
          # #############-
          # ## MCHelper Incomplete UI----
          # #############-
          , tabPanel(
            title = "Incomplete models", value = "9"
            , curationUI(
              id = "mchIncomplete"
              , showBusco = FALSE
              , showFinish = FALSE
              , showRestart = TRUE
              , showReset = TRUE
            )
          )# end of tabPanel for Incomplete
          
          
          # #############-
          # ## MCHelper Final UI----
          # #############-
          , tabPanel(
            title = "Final library", value = "1011"
            , curationUI(
              id = "mchFinal"
              , showBusco = FALSE
              , showFinish = TRUE
              , showReset = FALSE #does not make sense here, only restart as there is no temporal library
            )
          )# end of tabPanel for Final lib construction and inspection
          
          # #############-
          # ## Review Discarded Sequences UI----
          # #############-
          , tabPanel(
            title = "Review discarded", value = "discarded"
            , h2("Review discarded sequences")
            , fluidRow(
              column(10,
                actionButton("teLoadDiscarded", label = "Load discarded sequences", icon = icon("sync"))
                , br()
                , br()
                , verbatimTextOutput("teDiscardedStatus")
              )
              , column(2, infoButtonUI("discardedInfo", label = "Help"))
            )
            , uiOutput("discardedInspectionUI")
          )# end of tabPanel for Review discarded sequences
        )# end MCHelper tabsetPanel
      )#end of tabItem for MCHelper
      )#end of tabItems
    ) #end dashboardBody
)#end of dashboardPage


mchelper_server <- function(input, output, session) {
  #Initialize internal objects----
  updateSelectizeInput(session, inputId = "teBuscoLib", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE))
  fileNames <- do.call(reactiveValues, initFiles())
  
  nCores <- reactiveVal(ceiling(min(parallel::detectCores()/2, 10)))
  
  # ---- Master reactive table --------------------------------------------
  masterTable <- reactive({
    mchStatus()
    buildMasterTable(fileNames) %>%
      as.data.frame() %>% #buildMasterTable keeps returning a tibble instead of a dataframe
      addActionButton() %>%
      addProgressBar()
  })
  
  teLibs <- reactiveValues()
  # teLibs <- list() #debugging
  teTables <- reactiveValues()
  
  # RM2 output ----
  ## Upload genome ----
  fileUploadServer("genome_upload", fileNames = fileNames)
  
  ## Render genomeData table ----
  
  output$genomeData <- renderDT({
    masterTable <- masterTable()
    if("Message" %in% colnames(masterTable)){
      masterTable <- masterTable %>%
        dplyr::select(Message)
    } else {
      masterTable <- masterTable %>%
        dplyr::select(Species, Strain, Genome_file, Progress, Action)
    }
    masterTable %>%
      datatable(
        escape = FALSE # Permite HTML en la tabla
        , rownames = FALSE
        , selection = "single" # Only one cell selection
        , options = list(autoWidth = TRUE, dom = "t")
        , callback = JS(
          "table.on('click', 'button', function() {",
          "  var btn_id = this.id;", # Get the ID of the button
          "  Shiny.setInputValue('selectedGenome', btn_id, {priority: 'event'});", # Send button ID to shiny server
          "});"
        )
      )
  })
  
  ## Select genomeData ----
  observeEvent(input$selectedGenome, {
    selectedRow <- input$selectedGenome %>% strsplit("_", fixed = TRUE) %>% unlist() %>% tail(1) %>% as.numeric()
    updateFileNames(fileNames, masterTable(), selectedRow)
    if(grepl(pattern = "run_", fixed = TRUE, x = input$selectedGenome)) {
      status <- masterTable()[selectedRow, "Status"]
      if(status >= 0) { #Then repeat modelling is finished/done
        updateTabItems(session, inputId = "appSidebar", selected = "teMchelper")
        updateTabsetPanel(session, inputId = "mchTabs", selected = "mchInput")
        # Send a message to user
        showModal(modalDialog(
          title = "Repeat modelling is finished, redirected to manual curation with MCHelper"
          , footer = modalButton("Close")
          , easyClose = TRUE
        ))
      } else {
        repeatModellingServer("runRepeat", fileNames = fileNames, masterTable, selectedRow = selectedRow, mchStatus)
      }
    } else if (grepl(pattern = "delete_", fixed = TRUE, x = input$selectedGenome)) {
      showModal(confirmModal())
    }
  })
  
  observeEvent(input$rmConfirm, {
    message("Removing assembly")
    message("Removing all data for the path", fileNames$teBase)
    fileNames$teBase %>% unlink(recursive = TRUE, expand = FALSE)
    removeModal()
    fileNames$teGenomes <- initFiles()$teGenomes
  })
  #############-
  # Main for MCHelper pipeline----
  #############-
  
  output$teData <- renderDT({
    masterTable <- masterTable()
    if("Message" %in% colnames(masterTable)){
      masterTable <- masterTable %>%
        dplyr::select(Message)
    } else {
      masterTable <- masterTable %>%
        dplyr::select(Species, Strain, Genome_file, Raw_lib, Progress, Action)
    }
    masterTable %>%
      datatable(
        rownames = FALSE
        , escape = FALSE
        , options = list(autoWidth = TRUE, dom = "t")
        , selection = "single" # Permitir selección de una sola celda
        , callback = JS(
          "table.on('click', 'button', function(e) {",
          "  e.stopPropagation();", #to avoid file selection on button selection
          "  var btn_id = this.id;", # Get the ID of the button
          "  Shiny.setInputValue('selectedLib', btn_id, {priority: 'event'});", # Send button ID to shiny server
          "});"
        )
      )
  })
  
  mchStatus <- reactiveVal("mchInput")
  
  ## Select TE lib to continue analyzing----
  observeEvent(input$selectedLib, {
    btn_id <- input$selectedLib
    i <- sub(".*_", replacement = "", btn_id)
    updateFileNames(fileNames, masterTable(), i)
    
    if(grepl("delete", btn_id)) {
      showModal(confirmModal())
    } else if(grepl("run", btn_id)){
      status <- masterTable()[i, "Status"]
      if(status >= 0) {
        message("Selecting a strain to manually curate")
        mchStatus(status)
        loadLibs(fileNames, teLibs)
      } else {
        showModal(modalDialog(
          title = "Please run repeat modeller tools first!"
          , footer = modalButton("Ok!")
        ))
        updateTabItems(session, inputId = "appSidebar", selected = "teRepeatModelling")
      }
    }
    
  }, once = FALSE)
  
  observe({
    status <- mchStatus()
    updateTabsetPanel(session, inputId = "mchTabs"
                      , selected = ifelse(grepl(as.character(status), x = "01234"), yes = "01234"
                                          , no = ifelse(grepl(as.character(status), x = "567"), yes = "567"
                                                        , no = ifelse(grepl(status, x = "1011"), yes = "1011", no = as.character(status))))
    )
  })
  
  observeEvent(input$mchTabs, {
    if(input$mchTabs == "mchInput") {
      cat("MCH Tab seleccionado", input$mchTabs)
      fileNames <- initFiles()
      teLibs <- reactiveValues()
      mchStatus("mchInput")
    }
  })
  
  ## Upload TE lib data----
  fileUploadServer("rawLib", fileNames = fileNames)
  
  ## 1 Automatic module against clean families  from RM2----
  curationServer(
    id = "mchAuto",
    fileNames = fileNames,
    teLibs    = teLibs,
    nCores = nCores()
    , mchStatus = mchStatus
    , selectedLibs = "Repeat|Clean|Curated|Complete|Incomplete"
    , showTrim = TRUE
    , showNext = FALSE
    , showPrev = FALSE
    , showAnnotate = FALSE
    , showSave = TRUE
    , showDiscard = TRUE
    , showStand = FALSE
    , md_path = "docs/autoCurationHelp.md"
    , mchDb = fileNames$teMchDb
  )
  
  ## 2 Complete models module ----
  curationServer(
    id = "mchComplete",
    fileNames = fileNames,
    teLibs    = teLibs,
    nCores = nCores()
    , mchStatus = mchStatus
    , selectedLibs = "CuratedLib|Complete|80"
    , showTrim = TRUE
    , showNext = FALSE
    , showPrev = FALSE
    , showAnnotate = FALSE
    , showSave = TRUE
    , showDiscard = TRUE
    , showStand = TRUE
    , md_path = "docs/completeCurationHelp.md"
    , mchDb = fileNames$teMchDb
  )


  ## 3 Standby models  ----
  curationServer(
    id = "mchStandby",
    fileNames = fileNames,
    teLibs    = teLibs,
    nCores = nCores()
    , mchStatus = mchStatus
    , selectedLibs = "Standby|70"
    , showTrim = TRUE
    , showNext = FALSE
    , showPrev = FALSE
    , showAnnotate = FALSE
    , showSave = TRUE
    , showDiscard = TRUE
    , showStand = FALSE
    , md_path = "docs/standbyCurationHelp.md"
    , mchDb = fileNames$teMchDb
  )
  
  ## 4 Incomplete models module ----
  curationServer(
    id = "mchIncomplete",
    fileNames = fileNames,
    teLibs    = teLibs,
    nCores = nCores()
    , mchStatus = mchStatus
    , selectedLibs = "CuratedLib|Incomplete"
    , showTrim = TRUE
    , showNext = FALSE
    , showPrev = FALSE
    , showAnnotate = FALSE
    , showSave = TRUE
    , showDiscard = TRUE
    , showStand = FALSE
    , md_path = "docs/incompleteCurationHelp.md"
    , mchDb = fileNames$te70InputDb
  )
  
  #############-
  ## 5 Final MCHelper module----
  #############-
  curationServer(
    id = "mchFinal",
    fileNames = fileNames,
    teLibs    = teLibs,
    nCores = nCores()
    , mchStatus = mchStatus
    , selectedLibs = "Auto|Recov|FiltLib|FinalNR"
    , showTrim = FALSE
    , showNext = TRUE
    , showPrev = TRUE
    , showAnnotate = TRUE
    , showSave = FALSE
    , showDiscard = TRUE
    , showStand = FALSE
    , md_path = "docs/finalCurationHelp.md"
    , mchDb = fileNames$teMchDb # This is just for UI reasons, but in principle in this module only TE-aid is executed and database is not needed.
  )

  #############-
  ## 6 Review Discarded Sequences module----
  #############-
  
  markdownInfoServer(
    id = "discardedInfo",
    md_path = "docs/reviewDiscardedHelp.md",
    title = "Review Discarded Sequences Help"
  )
  
  discardedLogState <- reactiveVal(NULL)
  discardedPipeState <- reactiveVal(FALSE)
  
  ## Load discarded sequences button ----
  observeEvent(input$teLoadDiscarded, {
    # Prevent multiple concurrent runs
    if(!is.null(discardedLogState()) || discardedPipeState()) {
      output$teDiscardedStatus <- renderText({
        "Already loading or processing discarded sequences. Please wait."
      })
      return(NULL)
    }
    
    # Check if curation is not finished
    if(file.exists(fileNames$teFinishLog)) {
      output$teDiscardedStatus <- renderText({
        "Cannot review discarded sequences: Curation has been finished."
      })
      return(NULL)
    }
    
    # Create the DiscardedSeqs folder
    if(!dir.exists(fileNames$teDiscardedDir)) {
      dir.create(fileNames$teDiscardedDir, recursive = TRUE)
    }
    
    # List all potential discarded_sequences.fa files
    discardedFiles <- c(
      file.path(fileNames$teAutoMiDir, "discarded_sequences.fa"),
      file.path(fileNames$te80OutDir, "discarded_sequences.fa"),
      file.path(fileNames$teIncompleteMiDir, "discarded_sequences.fa"),
      file.path(fileNames$teFinalMiDir, "discarded_sequences.fa")
    )
    
    # Filter only existing files
    existingFiles <- discardedFiles[file.exists(discardedFiles)]
    
    if(length(existingFiles) == 0) {
      output$teDiscardedStatus <- renderText({
        "No discarded sequences found. Please run the curation pipeline first."
      })
      return(NULL)
    }
    
    # Read all discarded sequences and combine them
    allDiscarded <- lapply(existingFiles, function(file) {
      tryCatch({
        Biostrings::readDNAStringSet(file)
      }, error = function(e) {
        cat("Error reading", file, ":", e$message, "\n")
        NULL
      })
    })
    
    # Remove NULL entries and combine
    allDiscarded <- allDiscarded[!sapply(allDiscarded, is.null)]
    
    if(length(allDiscarded) == 0) {
      output$teDiscardedStatus <- renderText({
        "Error: Could not read any discarded sequences files."
      })
      return(NULL)
    }
    
    # Combine all sequences
    combinedDiscarded <- do.call(c, allDiscarded)
    
    if(length(combinedDiscarded) == 0) {
      output$teDiscardedStatus <- renderText({
        "No discarded sequences to review."
      })
      return(NULL)
    }
    
    # Remove duplicates based on sequence names
    uniqueNames <- unique(names(combinedDiscarded))
    if(length(uniqueNames) < length(combinedDiscarded)) {
      cat("Removing", length(combinedDiscarded) - length(uniqueNames), "duplicate sequences\n")
      # Keep only the first occurrence of each sequence name
      combinedDiscarded <- combinedDiscarded[!duplicated(names(combinedDiscarded))]
    }
    
    # Write combined discarded sequences
    Biostrings::writeXStringSet(combinedDiscarded, filepath = fileNames$teAllDiscardedLib)
    
    output$teDiscardedStatus <- renderText({
      paste0("Loaded ", length(combinedDiscarded), " unique discarded sequences from ", 
             length(existingFiles), " source files. Running manual inspection...")
    })
    
    # Run manual inspection on discarded sequences
    run_MCH_MI(
      libPath = fileNames$teAllDiscardedLib,
      genome = fileNames$teGenome,
      outDir = fileNames$teDiscardedMiDir,
      cores = nCores(),
      logFile = fileNames$teDiscardedMiLog,
      dbFile = fileNames$teMchDb
    )
    
    # Monitor the log file
    discardedLogState(logPanelServer("discardedMI", 
                                      log_path = fileNames$teDiscardedMiLog, 
                                      title = "Log of MI for Discarded sequences"))
  })
  
  # Wait for MI to finish before showing manual inspection UI
  observeEvent(discardedLogState(), {
    req(discardedLogState())
    
    observeEvent(discardedLogState()$finished(), {
      req(discardedLogState()$finished())
      
      # Load the library
      loadLibs(fileNames, teLibs)
      
      output$teDiscardedStatus <- renderText({
        "Manual inspection completed. You can now review the discarded sequences below."
      })
      
      # Set pipe state to TRUE to trigger UI and server
      discardedPipeState(TRUE)
    }, once = TRUE)
    
  }, once = TRUE)
  
  ## Render manual inspection UI for discarded sequences ----
  output$discardedInspectionUI <- renderUI({
    req(discardedPipeState())
    
    manualInspectionUI(
      "discardedInspection",
      showTrim     = FALSE,
      showDiscard  = FALSE,
      showStand    = FALSE,
      showSave = FALSE,
      showNext = TRUE,
      showPrev = TRUE,
      showAnnotate = FALSE
    )
  })
  
  ## Manual inspection server for discarded sequences ----
  observeEvent(discardedPipeState(), {
    req(discardedPipeState())
    
    manualInspectionServer(
      id = "discardedInspection"
      , fileName = reactive(fileNames$teAllDiscardedLib)
      , genome = reactive(fileNames$teGenome)
      , fileNames = fileNames
      , mchStatus = mchStatus
      , teLibs = teLibs
      , md_path = "docs/manualInspectionHelp.md"
    )
  }, once = TRUE)

  #############-
  ## End of MCHelper pipeline----
  #############-

  # #############-
  # ## RepeatMasker and OneCode ----
  # #############-
}


# Run App ----

shinyApp(
  ui = mchelper_ui,
  server = mchelper_server, options = list(host="0.0.0.0", port = 3001)
)


