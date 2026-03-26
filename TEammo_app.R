# setwd("~/6_TransposableElements/TEammo/")

# Check if dev mode is enabled (show delete button)
# Set DEV_MODE environment variable to "true" to enable developer options:
# - Delete buttons in master table
dev_mode <- Sys.getenv("DEV_MODE", "false") == "true"

# Demo mode: when CREDENTIALS_FILE env var is set, show the login gate.
# Pass --credentials /path/to/credentials.tsv to run_app.sh to enable.
credentials_file <- Sys.getenv("CREDENTIALS_FILE", "")
demo_mode <- nchar(credentials_file) > 0

# if(!require("BiocManager", character.only = T)) install.packages("BiocManager")
pkgs.list <- readLines("r-requirements.txt")
cat("Loading packages.....\n")
for (i in 1:length(pkgs.list)){
  if (dev_mode) {
    require(pkgs.list[i], character.only = TRUE)
  } else {
    suppressPackageStartupMessages(require(pkgs.list[i], character.only = TRUE))
  }
  # if(!require(pkgs.list[i], character.only = T)){
  #   # BiocManager::install(pkgs.list[i], Ncpus = ceiling(parallel::detectCores()/1.7))
  #   # require(pkgs.list[i], character.only = TRUE)
  # }else{require(pkgs.list[1],character.only = TRUE)}
}
cat("Packages loaded\n")

# Load app modules
invisible(
  lapply(
    list.files("modules", pattern = "\\.R$", full.names = TRUE),
    source
  )
)

# Load app functions
invisible(
  lapply(
    list.files("R", pattern = "\\.R$", full.names = TRUE),
    source
  )
)
source("TEammo_functions.R")

fileSizeLimit <- 100 #file upload size limit in MB
options(shiny.maxRequestSize = fileSizeLimit*1024^2) 
fileSizeLog <- paste0("###### ⚠️ Important #####
    #### Upload size is limited to ", fileSizeLimit, " MB 
    ####you can adjust accordingly by changing variable fileSizeLimit for longer genomes/raw libraries.\n##########\n")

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
  cat("BUSCO library for diptera not found, downloading version 12 ----\n")
  system("wget https://busco-data.ezlab.org/v5/data/lineages/diptera_odb12.2025-07-01.tar.gz -O - > data/BUSCO_libs/diptera_odb12.2025-07-01.tar.gz && cd data/BUSCO_libs && tar xzf diptera_odb12.2025-07-01.tar.gz")
  cat("Concatenating hmm files into one species file.....\n")
  system("cat data/BUSCO_libs/diptera_odb12/hmms/*.hmm > data/BUSCO_libs/diptera_odb12_ALL.hmm")
  cat("Cleanning intermediate files ----\n")
  system("rm -rd data/BUSCO_libs/*.tar.gz data/BUSCO_libs/diptera_odb12")
}else{cat("Diptera busco lib already existing\n\n")}

#check for MCHelper databases ----
if(!file.exists("mchelper-ats/db/allDatabases.clustered_rename.fa")){
  cat("\nAdding MCHelper databases ----\n")
  system("unzip -o -d mchelper-ats/db/ 'mchelper-ats/db/*.zip'")
  system2("conda"
    , args = c(
      "run -n TEammo --no-capture-output makeblastdb"
      , "-in mchelper-ats/db/allDatabases.clustered_rename.fa"
      , "-dbtype nucl"
      )
    , stdout = ""
    , stderr = NULL
  )
  cat("MCHelper databases created (only shown first time executed) ----\n")
}else{cat("MCHelper databases already exist ----\n")}

#adding Repet databases
if(!file.exists("mchelper-ats/db/Pfam35.0.hmm")){
  cat("Downloading protein database from Dfam (Pfam35.0)....\n")
  system("wget https://urgi.versailles.inrae.fr/download/repet/profiles/ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("tar xvf ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("mv ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm mchelper-ats/db/Pfam35.0.hmm")
  system("rm ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
}else{cat("Pfam database already existing ----\n")}

#unzipping library for cross_match
if(!file.exists("Curation_toolkit/fastalib_Repbase_JS.fasta")){
  cat("fastalib_Repbase_JS.fasta library not found, checking if gzipped file is present....\n")
  if(file.exists("Curation_toolkit/fastalib_Repbase_JS.fasta.gz")) {
    system("gunzip -k Curation_toolkit/fastalib_Repbase_JS.fasta.gz")
    cat("fastalib for curation toolkit cross_match created....\n")
  } else{
    stop("Please check TEammo installation, Curation_toolkit not found.")
  }
}


FL_thresh <- 0.9 #set by default by TE-Aid, MCHelper states it at 0.94, optimum would be to take the input of MCHelper
os <- 400 #min ORF length

#############-
## App UI ----
#############-
mchelper_ui <- dashboardPage(
  title = "TEammo", skin = "yellow"
  , dashboardHeader(title = span(tagList(icon("yammer", lib = "font-awesome"),"TEammo")))
  , dashboardSidebar(
    sidebarMenu(
      id = "appSidebar"
      # menuItem("Genome assembly", tabName = "teGenomeAssembly", badgeColor = "red", badgeLabel = "dev"),
      , menuItem("Repeat finder", tabName = "teRepeatModelling")
      , menuItem("TE curation", tabName = "teMchelper", selected = TRUE)
      , menuItem("TE annotation", tabName = "teAnnotation", selected = FALSE, badgeColor = "orange", badgeLabel = "dev")
      , selectInput("fontSize", "Text size:",
                    choices = c("Normal" = "16px",
                                "Large" = "18px",
                                "Extra Large" = "20px"))
    )
  )# end dashboardSidebar
  , dashboardBody(
    # add_busy_spinner(spin = "fading-circle", position = "full-page")
    shinyjs::useShinyjs()
    , # Login overlay — only shown in demo mode (CREDENTIALS_FILE env var set)
    if (demo_mode) div(
      id = "loginOverlay",
      style = "position:fixed;top:0;left:0;width:100%;height:100%;z-index:9999;",
      loginUI("auth")
    )
    , tags$head(
      
      # JS handler
      tags$script(HTML("
        Shiny.addCustomMessageHandler('changeFontSize', function(size) {
          document.documentElement.style.setProperty('--app-font-size', size);
        });

        // Auth-cookie helpers (8-hour session persistence)
        var AUTH_COOKIE_NAME = 'teammo_auth';
        function setAuthCookie() {
          var d = new Date();
          d.setTime(d.getTime() + 8 * 60 * 60 * 1000);
          document.cookie = AUTH_COOKIE_NAME + '=1;expires=' + d.toUTCString() + ';path=/;SameSite=Lax';
        }
        function getAuthCookie() {
          var m = document.cookie.match('(^|;\\\\s*)' + AUTH_COOKIE_NAME + '=([^;]*)');
          return m ? m[2] : '';
        }
        Shiny.addCustomMessageHandler('setAuthCookie', function(msg) {
          setAuthCookie();
        });
        // On Shiny connection, auto-authenticate if a valid cookie is present
        $(document).on('shiny:connected', function() {
          if (getAuthCookie() === '1') {
            var el = document.getElementById('loginOverlay');
            if (el) el.style.display = 'none';
            Shiny.setInputValue('auth_cookie_present', true, {priority: 'event'});
          }
        });
      ")),
      
      # CSS override AdminLTE
      tags$style(HTML("
        body,
        .content-wrapper,
        .box,
        .box-body,
        .main-sidebar {
          font-size: var(--app-font-size, 14px) !important;
        }
        
        table.dataTable {
          font-size: inherit !important;
          table-layout: fixed !important;
        }
        table.dataTable td {
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
        }
      "))
    )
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
              , h1("De novo TE library generation")
              , p("Generate transposable element libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment. Both tools run on the entire genome assembly with default parameters.")
              , column(12, DTOutput("genomeData"), style = "height: 40vh; overflow-y: scroll;overflow-x: scroll;")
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
            , column(12, DTOutput("teData"), style = "height: 40vh; overflow-y: scroll;overflow-x: scroll;")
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
        )# end MCHelper tabsetPanel
      )#end of tabItem for MCHelper
      
      # #############-
      # ## Annotation tabItem ----
      # #############-
      , tabItem(
        tabName = "teAnnotation"
        , tabsetPanel(
          id = "annTabs"
          # #############-
          # ## Annotation Input UI----
          # #############-
          , tabPanel(
            title = "Select Data", value = "annInput"
            , column(12, DTOutput("teAnnotationData"), style = "height: 40vh; overflow-y: scroll;overflow-x: scroll;")
            , br()
            , p("Select an assembly with finished curation to proceed with annotation.")
          )
          # #############-
          # ## Annotation Pipeline UI----
          # #############-
          , tabPanel(
            title = "Annotation Pipeline", value = "annPipeline"
            , annotationUI(id = "annotation")
          )
        )# end annotation tabsetPanel
      )#end of tabItem for Annotation
      )#end of tabItems
    ) #end dashboardBody
)#end of dashboardPage


mchelper_server <- function(input, output, session) {

  #############-
  ## Login gate ----
  #############-
  
  if (demo_mode) {
    authenticated <- reactiveVal(FALSE) # init server as not authenticated
    
    authenticated <- loginServer("auth", credentials_file = credentials_file, authenticated = authenticated)

    # Auto-authenticate when a valid 8-hour cookie is detected by the browser
    observeEvent(input$auth_cookie_present, {
      if (isTRUE(input$auth_cookie_present)) {
        authenticated(TRUE)
      }
    })

    observeEvent(authenticated(), {
      if (authenticated()) {
        shinyjs::hide("loginOverlay")
        # Only show the notification on an explicit login (not on cookie auto-login)
        if (!isTRUE(input$auth_cookie_present)) {
          showNotification("Login successful!", type = "message", duration = 3)
        }
        initMainServer(input, output, session)
      }
    })
  } else {
    # No demo mode — go straight to the app
    initMainServer(input, output, session)
  }

}

#############-
## Main app server (runs only after login) ----
#############-
initMainServer <- function(input, output, session) {
  
  observe({
    session$sendCustomMessage("changeFontSize", input$fontSize)
  })
  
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
  
  renderMasterDT <- function(cols) {
    renderDT({
      tbl <- masterTable()
      
      if ("Message" %in% colnames(tbl)) {
        tbl <- tbl %>% dplyr::select(Message)
      } else {
        tbl <- tbl %>% dplyr::select(dplyr::all_of(cols))
      }
      
      datatable(
        tbl,
        escape = FALSE,
        rownames = FALSE,
        selection = "single",
        options = list(
          paging = FALSE, dom = "t"
          , autoWidth = FALSE
          , columnDefs = list(
            list(className = 'dt-center', targets = "_all") # to center text in the table
          )
        ),
        callback = JS(
          "table.on('click', 'button', function(e) {",
          "  e.stopPropagation();",
          "  Shiny.setInputValue('masterAction', this.id, {priority: 'event'});",
          "});"
        )
      )
    })
  }
  
  output$genomeData <- renderMasterDT(
    c("Species", "Strain", "Genome", "Progress", "Action")
  )
  
  # Master action button ----
  observeEvent(input$masterAction, {
    
    btn_id <- input$masterAction
    parts <- strsplit(btn_id, "_")[[1]]
    
    action <- parts[1]
    i      <- as.numeric(parts[2])
    
    # get the context where the button has been pressed
    context <- if (input$appSidebar == "teRepeatModelling") {
      "genome"
    } else if (input$appSidebar == "teMchelper") {
      "te"
    } else if (input$appSidebar == "teAnnotation") {
      "annotation"
    } else {
      NA
    }
    
    
    tbl <- masterTable()
    
    # Ensure master table has a stable schema for updateFileNames()
    if (!"Raw_file" %in% colnames(tbl)) {
      tbl$Raw_file <- NA_character_
    }
    
    updateFileNames(fileNames, tbl, i)
    status <- tbl[i, "Status"]
    
    # Detect assembly change and clear state
    newAssemblyKey <- paste(tbl[i, "Species"], tbl[i, "Strain"], sep = "/")
    if (!is.null(currentAssembly()) && currentAssembly() != newAssemblyKey) {
      cat("Assembly changed from", currentAssembly(), "to", newAssemblyKey, "- clearing state\n")
      clearTeLibs()
      clearMIOutputs()
      mchStatus("mchInput")
    }
    currentAssembly(newAssemblyKey)
    
    if (action == "delete") {
      showModal(confirmModal())
      return()
    }
    
    if (action == "run") {
      
      if (context == "genome") {
        
        if (status >= 0) {
          updateTabItems(session, "appSidebar", "teMchelper")
          updateTabsetPanel(session, "mchTabs", "mchInput")
          
          showModal(modalDialog(
            title = "TE modeling finished",
            footer = modalButton("Close"),
            easyClose = TRUE
          ))
          
        } else {
          repeatModellingServer(
            "runRepeat",
            fileNames = fileNames,
            masterTable = masterTable,
            selectedRow = i,
            mchStatus = mchStatus
          )
        }
        
      } else if (context == "te") {
        
        if (status >= 0) {
          mchStatus(status)
          loadLibs(fileNames, teLibs)
          updateTabItems(session, "appSidebar", "teMchelper")
        } else if (status == -2) {
          # RM2 is still running - show log panel
          showModal(modalDialog(
            title = "TE modeling in progress",
            "RepeatModeler2 is still running. Please wait for it to complete before starting curation.",
            footer = modalButton("Ok")
          ))
          
          # Show RM2 log panel
          strain <- fileNames$teGenome %>% parsePath(position = 4)
          tmpRm2 <- grep("RM_", fixed = TRUE, x = list.dirs(fileNames$rm2Dir, recursive = FALSE), value = TRUE)
          if(length(tmpRm2) > 0) {
            rm2TmpLog <- list.files(tmpRm2, pattern = "rmod.log$", recursive = TRUE, full.names = TRUE)[1]
            if(!is.na(rm2TmpLog) && file.exists(rm2TmpLog)) {
              logPanelServer(id = "RM2_status", log_path = rm2TmpLog, title = "RM2 is running!", finished_token = "Program Time:")
            }
          }
        } else {
          showModal(modalDialog(
            title = "Please run TE modeling first",
            footer = modalButton("Ok")
          ))
          updateTabItems(session, "appSidebar", "teRepeatModelling")
        }
      } else if (context == "annotation") {
        
        # For annotation context, only allow status = 11 (finished curation)
        if (status == 11) {
          # Load libraries and update file paths
          loadLibs(fileNames, teLibs)
          updateTabItems(session, "appSidebar", "teAnnotation")
          updateTabsetPanel(session, "annTabs", "annPipeline")
        } else {
          showModal(modalDialog(
            title = "Curation not finished",
            "Please finish the curation process in MCHelper before running annotation.",
            footer = modalButton("Ok")
          ))
          updateTabItems(session, "appSidebar", "teMchelper")
        }
      }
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
  
  output$teData <- renderMasterDT(
    c("Species", "Strain", "Genome", "Raw_lib", "Progress", "Action")
  )
  
  # Render annotation table - only show finished curations (status = 11)
  output$teAnnotationData <- renderDT({
    tbl <- masterTable()
    
    if ("Message" %in% colnames(tbl)) {
      tbl <- tbl %>% dplyr::select(Message)
    } else {
      # Filter to only show finished curations (status = 11)
      tbl <- tbl %>% 
        dplyr::filter(Status == 11) %>%
        dplyr::select(Species, Strain, Genome, Raw_lib, Progress, Action)
      
      if (nrow(tbl) == 0) {
        tbl <- data.frame(Message = "No finished curations available. Please complete curation in MCHelper first.")
      }
    }
    
    datatable(
      tbl,
      escape = FALSE,
      rownames = FALSE,
      selection = "single",
      options = list(paging = FALSE, dom = "t"),
      callback = JS(
        "table.on('click', 'button', function(e) {",
        "  e.stopPropagation();",
        "  Shiny.setInputValue('masterAction', this.id, {priority: 'event'});",
        "});"
      )
    )
  })
  
  mchStatus <- reactiveVal("mchInput")
  
  # Track the current assembly to prevent stale pipeline callbacks
  currentAssembly <- reactiveVal(NULL)
  
  observe({
    status <- mchStatus()
    updateTabsetPanel(session, inputId = "mchTabs"
                      , selected = ifelse(grepl(as.character(status), x = "01234"), yes = "01234"
                                          , no = ifelse(grepl(as.character(status), x = "567"), yes = "567"
                                                        , no = ifelse(grepl(status, x = "1011"), yes = "1011", no = as.character(status))))
    )
  })
  
  # Helper function to clear teLibs reactive values
  clearTeLibs <- function() {
    # Get all names from teLibs
    libNames <- names(reactiveValuesToList(teLibs))
    # Set each to NULL
    for (name in libNames) {
      teLibs[[name]] <- NULL
    }
  }
  
  # Helper function to nullify MI plot outputs using regex
  clearMIOutputs <- function() {
    # Get all output names
    outputNames <- names(output)
    
    # Find MI plot outputs using pattern matching
    # Pattern 1: Outputs at inspection sub-module level (e.g., mchAuto-inspection-teConsDivergence)
    miInspectionPattern <- "^mch(Auto|Complete|Standby|Incomplete|Final)-inspection-(teConsDivergence|teConsCoverage|teConsSelf|teConsStructure|teCoding|teStructure|telClass|teLibReview|teStatus|teSeq)$"
    # Pattern 2: Outputs at module level (e.g., mchAuto-manualInspection, mchAuto-libPlot)
    miModulePattern <- "^mch(Auto|Complete|Standby|Incomplete|Final)-(manualInspection|libPlot)$"
    
    miInspectionOutputs <- grep(miInspectionPattern, outputNames, value = TRUE)
    miModuleOutputs <- grep(miModulePattern, outputNames, value = TRUE)
    miOutputs <- c(miInspectionOutputs, miModuleOutputs)
    
    # Nullify all MI outputs
    nullifyOutput(miOutputs, output)
    
    cat("Cleared", length(miOutputs), "MI outputs (", length(miInspectionOutputs), "inspection +", length(miModuleOutputs), "module)\n")
  }
  
  # Observer for appSidebar changes (main sidebar menu)
  observeEvent(input$appSidebar, {
    cat("AppSidebar changed to:", input$appSidebar, "\n")
    # When switching away from teMchelper, clear all state
    if (input$appSidebar != "teMchelper") {
      clearTeLibs()
      clearMIOutputs()
      mchStatus("mchInput")
      currentAssembly(NULL)
    }
  })
  
  observeEvent(input$mchTabs, {
    if(input$mchTabs == "mchInput") {
      cat("MCH Tab selected:", input$mchTabs, "\n")
      # Clear all TE libraries and MI outputs when returning to mchInput tab
      clearTeLibs()
      clearMIOutputs()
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
    , currentAssembly = currentAssembly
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
    , currentAssembly = currentAssembly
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
    , currentAssembly = currentAssembly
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
    , currentAssembly = currentAssembly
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
    , showProgress = FALSE
    , md_path = "docs/finalCurationHelp.md"
    , mchDb = fileNames$teMchDb # This is just for UI reasons, but in principle in this module only TE-aid is executed and database is not needed.
    , currentAssembly = currentAssembly
  )

  #############-
  ## End of MCHelper pipeline----
  #############-

  #############-
  ## Annotation module ----
  #############-
  annotationServer(
    id = "annotation",
    fileNames = fileNames,
    teLibs = teLibs,
    nCores = nCores(),
    mchStatus = mchStatus,
    currentAssembly = currentAssembly,
    md_path = "docs/annotationHelp.md"
  )

  #############-
  ## End of Annotation module----
  #############-
}


# Run App ----
cat(fileSizeLog)
shinyApp(
  ui = mchelper_ui,
  server = mchelper_server, options = list(port = 38421)
)


