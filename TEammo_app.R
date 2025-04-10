if(!require("BiocManager", character.only = T)) install.packages("BiocManager")
pkgs.list <- readLines("r-requirements.txt")

# setwd("~/6_TransposableElements/TEammo/")
for (i in 1:length(pkgs.list)){
  if(!require(pkgs.list[i], character.only = T)){
    BiocManager::install(pkgs.list[i])
    require(pkgs.list[i], character.only = TRUE)
  }else{require(pkgs.list[1],character.only = TRUE)}
}

source("TEammo_functions.R")
options(shiny.maxRequestSize = 100*1024^2) # 100 MB, change according to genome sizes to upload
use_condaenv("MCHelper")
teClassification <- read.table("orozco_classification-2024_mchelper.csv", sep = ";", header = TRUE)
teClassification <- teClassification %>%
  mutate(AppName = paste(Class, Order, Superfamily, sep ="/") %>% sub("/$", "", .) %>% sub("/$", "", .))
teClassification <- rbind(
  teClassification
  , c("", "Unclassified", "", "Unclassified")
)

#check nematoda BUSCO libs
if(!file.exists("data/BUSCO_libs/nematoda_odb10_ALL.hmm")){
  dir.create("data/BUSCO_libs")
  cat("BUSCO library for nematode not found, downloading version 10 ----\n")
  system("wget https://busco-data.ezlab.org/v5/data/lineages/nematoda_odb10.2024-01-08.tar.gz -O - > data/BUSCO_libs/nematoda_odb10.2024-01-08.tar.gz && cd data/BUSCO_libs && tar xzf nematoda_odb10.2024-01-08.tar.gz")
  system("cat data/BUSCO_libs/nematoda_odb10/hmms/*.hmm > data/BUSCO_libs/nematoda_odb10_ALL.hmm")
  cat("Cleanning intermediate files ----\n")
  system("rm -rd data/BUSCO_libs/nematoda_odb10.2024-01-08.tar.gz data/BUSCO_libs/nematoda_odb10")
}else{cat("Nematode busco lib already existing")}

#check for MCHelper databases ----
if(!file.exists("mchelper-ats/db/allDatabases.clustered_rename.fa")){
  cat("Adding MCHelper databases ----\n")
  system("unzip -d mchelper-ats/db/ 'mchelper-ats/db/*.zip'")
  system("conda run -n MCHelper --no-capture-output makeblastdb -in mchelper-ats/db/allDatabases.clustered_rename.fa -dbtype nucl")
  cat("MCHelper databases created (only shown first time executed) ----\n")
}else{cat("MCHelper databases already exist ----\n")}

#adding Repet databases
if(!file.exists("mchelper-ats/db/Pfam35.0.hmm")){
  system("wget https://urgi.versailles.inrae.fr/download/repet/profiles/ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("tar xvf ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
  system("mv ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm mchelper-ats/db/Pfam35.0.hmm")
  system("rm ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz")
}else{cat("Pfam database already existing ----\n")}

# #####-
# # Debug----
# # #####-
# setwd("~/6_TransposableElements/")
# source("TEammo/TEammo_functions.R")
# input <- list()
# input$teBuscoLib <- "data/BUSCO_libs/nematoda_odb10_ALL.hmm"
# input$leftTrim <- 2
# input$rightTrim <- 70
# fileNames <- list(teGenomes = list.files(path = "./data/0_raw", pattern = glob2rx("*a"), recursive = TRUE, full.names = TRUE) %>%
#                     subset(!grepl(pattern = "RM_", x = ., fixed = TRUE))
#                   , teRm2Files = list.files("./data/RM2_output", pattern = "families.fa", recursive = TRUE, full.names = TRUE)%>%
#                     subset(!grepl(pattern = "RM_", x = ., fixed = TRUE))) #debugging
# teLibs <- list()
# helLibs <- list()
# clickData <- list()
# output <- list()
# teClassification <- read.table("TEammo/orozco_classification-2024_mchelper.csv", sep = ";", header = TRUE)
# teClassification <- teClassification %>%
#   mutate(AppName = paste(Class, Order, Superfamily, sep ="/") %>% sub("/$", "", .) %>% sub("/$", "", .))
# teClassification <- rbind(
#   teClassification
#   , c("", "Unclassified", "", "Unclassified")
# )


FL_thresh <- 0.9 #set by default by TE-Aid, MCHelper states it at 0.94, optimum would be to take the input of MCHelper
os <- 400 #min ORF length
mchelper_ui <- dashboardPage(
  title = "TEammo", skin = "yellow"
  , dashboardHeader(title = span(tagList(icon("yammer", lib = "font-awesome"),"TEammo")))
  , dashboardSidebar(
    sidebarMenu(
      menuItem("Genome assembly", tabName = "teGenomeAssembly", badgeColor = "red", badgeLabel = "dev")
      , menuItem("Repeat modelling", tabName = "teRepeatModelling", badgeColor = "red", badgeLabel = "dev")
      , menuItem("MCHelper", tabName = "teMchelper", selected = TRUE)
      , menuItem("HELIANO", tabName = "teHeliano", selected = FALSE)
    )
  )# end dashboardSidebar
  , dashboardBody(
    tabItems(
      tabItem(tabName = "teGenomeAssembly"
              , h1("Space to assemble genomes, either uploading self-generated data (long reads) or by SRA ids")
              , tabsetPanel(
                tabPanel(
                  title = "SRA ID"
                ) #end of tabPanel for SRA ID
                , tabPanel(
                  title = "Upload data"
                )
              ) #end of tabsetPanel for teGenomeAssembly
      )# end of tabItem for teGenomeAssembly
      , tabItem(tabName = "teRepeatModelling"
                , h1("Space to run either RM2 or any other repeat modeller")
                # #############-
                # ## RM2 Input UI----
                # #############-
                , DTOutput("genomeData")
                , fluidRow(
                  column(6,
                         fileInput("genomeFile", "Genome file:", accept = c(".fna", ".fa", ".fasta", ".zip", ".gz"))
                         #, fileInput("teRm2File", "Raw library:", accept = c(".fna", ".fa", ".fasta", ".zip", ".tar.gz"))
                  ),
                  column(6,
                         textInput("genomeSpecies", "Species:", placeholder = "Enter species name"),
                         textInput("genomeStrain", "Strain:", placeholder = "Enter strain name")
                  )
                ),
                actionButton("submitGenome", "Upload genome"),
                verbatimTextOutput("submitGenomeLog", placeholder = TRUE)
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
            , fluidRow(
              column(6,
                     fileInput("teGenomeFile", "Genome fasta:", accept = c(".fna", ".fa", ".fasta", ".zip", ".tar.gz")),
                     fileInput("teRm2File", "Raw library:", accept = c(".fna", ".fa", ".fasta", ".zip", ".tar.gz"))
              ),
              column(6,
                     textInput("teSpecies", "Species:", placeholder = "Enter species name"),
                     textInput("teStrain", "Strain:", placeholder = "Enter strain name")
              )
            ),
            actionButton("teSubmit", "Submit Data"),
            verbatimTextOutput("teUploadSummary", placeholder = TRUE)
            , verbatimTextOutput("debug")
          )
          # #############-
          # ## MCHelper curated UI----
          # #############-
          , tabPanel(
            title = "Automatic curation", value = "1234"
            # , h1("You have to run automatic module to start with annotation")
            , sidebarLayout(
              sidebarPanel = sidebarPanel(
                width = 4
                , fluidRow(
                  column(6, numericInput("teAutoModuleCores", label = "Number of cores", min = 1, max = parallel::detectCores(), value = round(parallel::detectCores()/1.25), width = "80%"))
                  , column(6, selectizeInput("teBuscoLib", label = "Busco library", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE)))
                  , column(6, actionButton("teAutoModuleRun", label = "Run or load\nautomatic module"))
                  , column(6, actionButton("teBuscoAdd", label = "Download BUSCO lib"))
                  , column(4, offset = 2, actionButton("teRestart", label = "Restart")) #this removes all curation folders
                  , column(4, offset = 1, actionButton("teReset", label = "Reset")) #this undoes the manual inspection
                )
              )#end of sidebarPanel for automatic tabPanel
              , mainPanel = mainPanel(
                fluidRow(
                  plotlyOutput("teNonCurated")
                )
              )#end of mainPanel for automatic tabPanle
            )#end of sidebarLayout for automatic tabpanel
            , h3("Manual reannotation")
            , sidebarLayout(
              sidebarPanel = sidebarPanel(
                width = 4
                , h5("TE library under inspection")
                , verbatimTextOutput("teManualInputLib", placeholder = TRUE)
                , selectizeInput("teManualSeq", label = "Select sequence to inspect", choices = NULL)
                , fluidRow(
                  column(3, numericInput("leftTrim", "Left trim", value = 0))
                  , column(3, numericInput("rightTrim", "Right trim", value = 0))
                  , column(6, selectizeInput("teDecision", label = "TE annotation", choices = teClassification$AppName))#Server side loading as we want to show current annotation # numericInput("teDecision", "Decision (1-42):", value = NA, min = 1, max = 42))
                )
                , fluidRow(
                  column(6, actionButton("teTrim", label = "Trim seq"))
                  , column(6, actionButton("teAnnotate", label = "Re-annotate"))
                  
                )
                , verbatimTextOutput("teTrimError")
                # , verbatimTextOutput("debug", placeholder = TRUE)
                , actionButton("teDiscard", label = "Discard seq")
                , tableOutput("teManualClass")
                , h4("TE coding")
                , tableOutput("teManualCoding")
                , h4("TE structure")
                , tableOutput("teManualStructure")
                , tableOutput("teManualStats")
              ) #end sidebarPanel for MCHelper_test
              , mainPanel = mainPanel(
                width = 8
                # , tableOutput("teManualCuratedClass")
                , fluidRow(
                  column(6, plotOutput("teConsDivergence"))
                  , column(6, plotlyOutput("teConsCoverage"))
                )
                , fluidRow(
                  column(6, plotOutput("teConsSelf"))
                  , column(6, plotOutput("teConsStructure"))
                )
              )# end of mainPanel for MCHelper
            )#end sidebarLayout for MCHelper
          ) #end tabPanel for Curated UI
          # #############-
          # ## MCHelper 80-80-80 UI----
          # #############-
          , tabPanel(
            title = "80-80-80 models", value = "56"
            , fluidRow(
              sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 4
                  , fluidRow(
                    h3("TE library to 80-80-80 blast")
                    , verbatimTextOutput("te80InputLib", placeholder = TRUE)
                    , h3("TE database file")
                    , verbatimTextOutput("teMchDb", placeholder = TRUE)
                    # , selectizeInput(inputId = "te80InputLib", label = "Complete sequences Input"
                    #                  , choices = list.files(pattern = "^complete_models.fa", recursive = TRUE, full.names = TRUE)
                    # )
                    , column(6, actionButton("te80ModuleRun", label = "Run 80-80-80 model"))
                    , column(6, actionButton("te80Restart", label = "Restart 808080 models"))
                  )
                )# end of sidebarPanel for 80-80-80 models
                , mainPanel = mainPanel(
                  plotlyOutput("te80InputPlot")
                  # column(6, plotOutput("te80InputPlot"))
                  # , column(6, verbatimTextOutput("te80ModelLog", placeholder = TRUE))
                )#end of mainPanel for 80-80-80 models input
              )#end of sidebarLayout for 80-80-80 input
            )#end of fluidRow for contain run 808080 models input
            , fluidRow(
              h1("TE Aid plots for curation")
              , sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 4
                  , h3("Manual reannotation")
                  , h5("TE library under inspection")
                  , verbatimTextOutput("teNon80Lib", placeholder = TRUE)
                  , selectizeInput("te80Seq", label = "Select sequence to inspect", choices = NULL)
                  , textOutput("te80Message")
                  , fluidRow(
                    column(3, numericInput("leftTrim80", "Left trim", value = 0))
                    , column(3, numericInput("rightTrim80", "Right trim", value = 0))
                    , column(6, selectizeInput("te80Decision", label = "TE annotation", choices = teClassification$AppName))#Server side loading as we want to show current annotation # numericInput("teDecision", "Decision (1-42):", value = NA, min = 1, max = 42))
                  )
                  , fluidRow(
                    column(3, actionButton("te80Trim", label = "Trim seq"))
                    , column(3, actionButton("te80Discard", label = "Discard seq"))
                    , column(3, actionButton("te80Stand", label = "Stand by seq"))
                    , column(3, actionButton("te80Annotate", label = "Re-annotate TE"))
                  )
                  # , verbatimTextOutput("te80TrimError")
                  
                  , tableOutput("te80Class")
                  , h4("TE coding")
                  , tableOutput("te80Coding")
                  , h4("TE structure")
                  , tableOutput("te80Structure")
                  , tableOutput("te80Stats")
                ) #end sidebarPanel for MCHelper_test
                , mainPanel = mainPanel(
                  width = 8
                  # , tableOutput("te80CuratedClass")
                  , fluidRow(
                    column(6, plotOutput("te80ConsDivergence"))
                    , column(6, plotlyOutput("te80ConsCoverage"))
                  )
                  , fluidRow(
                    column(6, plotOutput("te80ConsSelf"))
                    , column(6, plotOutput("te80ConsStructure"))
                  )
                )# end of mainPanel for MCHelper
              )#end sidebarLayout for MCHelper
            )#end of fluidRow for non808080 Manual inspection
          )# end of tabPanel for 80-80-80
          # #############-
          # ## MCHelper 70-70-70 UI----
          # #############-
          , tabPanel(
            title = "70-70-70 models", value = "7"
            , fluidRow(
              sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 4
                  , h5("TE library under inspection")
                  , verbatimTextOutput("te70InputLib", placeholder = TRUE)
                  # , selectizeInput(inputId = "te70InputLib", label = "Complete sequences Input"
                  #                  , choices = list.files(pattern = "standby_complete.fa", recursive = TRUE, full.names = TRUE)
                  # )
                  , actionButton("te70ModuleRun", label = "Run 70-70-70 model")
                  , actionButton("te70Restart", label = "Restart 70 models")
                )# end of sidebarPanel for 70-70-70 models
                , mainPanel = mainPanel(
                  plotlyOutput("te70InputPlot")
                  # column(6, plotOutput("te70InputPlot"))
                  # , column(6, verbatimTextOutput("te70ModelLog", placeholder = TRUE))
                )#end of mainPanel for 70-70-70 models input
              )#end of sidebarLayout for 70-70-70 input
            )#end of fluidRow for contain run 707070 models
          )# end of tabPanel for 70-70-70
          # #############-
          # ## MCHelper Incomplete UI----
          # #############-
          , tabPanel(
            title = "Incomplete models", value = "8"
            , fluidRow(
              sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 4
                  , fluidRow(
                    h5("Incomplete TE library")
                    , verbatimTextOutput("teIncompleteInputLib", placeholder = TRUE)
                    , column(4, actionButton("teIncompleteModuleRun", label = "Run Incomplete module"))
                    , column(offset = 2, 4, actionButton("teIncompleteModuleRestart", label = "Restart Incomplete Module"))
                  )
                )# end of sidebarPanel for Incomplete-Incomplete-Incomplete models
                , mainPanel = mainPanel(
                  # column(6, plotOutput("teIncompleteInputPlot"))
                  # , column(6, verbatimTextOutput("teIncompleteModelLog", placeholder = TRUE))
                  plotlyOutput("teIncompleteInputPlot")
                )#end of mainPanel for Incomplete-Incomplete-Incomplete models input
              )#end of sidebarLayout for Incomplete-Incomplete-Incomplete input
            )#end of fluidRow for contain run IncompleteIncompleteIncomplete models
            , fluidRow(
              h1("TE Aid plots for curation")
              , sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 4
                  , h3("Manual reannotation")
                  , h5("TE library under inspection")
                  , verbatimTextOutput("teIncompleteNon80InputLib", placeholder = TRUE)
                  , selectizeInput("teIncompleteSeq", label = "Select sequence to inspect", choices = NULL)
                  , textOutput("teIncompleteMessage")
                  , fluidRow(
                    column(3, numericInput("leftTrimIncomplete", "Left trim", value = 0))
                    , column(3, numericInput("rightTrimIncomplete", "Right trim", value = 0))
                    , column(6, selectizeInput("teIncompleteDecision", label = "TE annotation", choices = teClassification$AppName))#Server side loading as we want to show current annotation # numericInput("teDecision", "Decision (1-42):", value = NA, min = 1, max = 42))
                  )
                  , fluidRow(
                    column(3, actionButton("teIncompleteTrim", label = "Trim seq"))
                    , column(3, actionButton("teIncompleteDiscard", label = "Discard seq"))
                    # , column(3, actionButton("teIncompleteStand", label = "Stand by seq"))
                    , column(3, actionButton("teIncompleteAnnotate", label = "Re-annotate TE"))
                  )
                  , tableOutput("teIncompleteClass")
                  , h4("TE coding")
                  , tableOutput("teIncompleteCoding")
                  , h4("TE structure")
                  , tableOutput("teIncompleteStructure")
                  , verbatimTextOutput("teIncompleteTrimError")
                  , tableOutput("teIncompleteStats")
                ) #end sidebarPanel for MCHelper_test
                , mainPanel = mainPanel(
                  width = 8
                  , fluidRow(
                    column(6, plotOutput("teIncompleteConsDivergence"))
                    , column(6, plotlyOutput("teIncompleteConsCoverage"))
                  )
                  , fluidRow(
                    column(6, plotOutput("teIncompleteConsSelf"))
                    , column(6, plotOutput("teIncompleteConsStructure"))
                  )
                )# end of mainPanel for MCHelper
              )#end sidebarLayout for MCHelper
            )#end of fluidRow for nonIncompleteIncompleteIncomplete Manual inspection
            
          )# end of tabPanel for Incomplete
          # #############-
          # ## MCHelper Final UI----
          # #############-
          , tabPanel(
            title = "Final library", value = 9
            # , h1("You have to run automatic module to start with annotation")
            , sidebarLayout(
              sidebarPanel = sidebarPanel(
                width = 3
                , fluidRow(
                  column(6, numericInput("teFinalCores", label = "Number of cores", min = 1, max = parallel::detectCores(), value = round(parallel::detectCores()/1.25), width = "80%"))
                  , column(6, actionButton("teAddLibToDb", label = "Add final library to DB"))
                )
                , fluidRow(
                  column(6, actionButton("teFinalModuleRun", label = "Run or load Final module"))
                  , column(6, checkboxInput(inputId = "teFinalShowLog", label = "Show log file", value = FALSE))
                )
              )#end of sidebarPanel for automatic tabPanel
              , mainPanel = mainPanel(
                plotlyOutput("teFinal")
                # uiOutput("debug")
                # , h2("MCHelper automatic log file")
              )#end of mainPanel for automatic tabPanle
            )#end of sidebarLayout for automatic tabpanel
            , fluidRow(
              h1("TE Structure information for review")
              , sidebarLayout(
                sidebarPanel = sidebarPanel(
                  width = 3
                  , h3("Manual Review")
                  , h4("Final TE library")
                  , verbatimTextOutput("teFinalLib", placeholder = TRUE)
                  , fluidRow(
                    column(7, selectizeInput("teFinalSeq", label = "Select sequence to inspect", choices = NULL))
                    , column(5, selectizeInput("teFinalAnnotation", label = "TE annotation", choices = teClassification$AppName))#Server side loading as we want to show current annotation # numericInput("teDecision", "Decision (1-42):", value = NA, min = 1, max = 42))
                  )
                  , fluidRow(
                    column(4, actionButton("teFinalPrev", label = "Previous seq"))
                    , column(3, actionButton("teFinalNext", label = "Next seq"))
                    , column(3, actionButton("teFinalDiscard", label = "Discard"))
                    , column(2, actionButton("teFinalSave", label = "Save"))
                  )
                  , tableOutput("teFinalClass")
                  , h4("TE coding")
                  , tableOutput("teFinalCoding")
                  , h4("TE structure")
                  , tableOutput("teFinalStructure")
                  , tableOutput("teFinalStats")
                ), mainPanel = mainPanel(
                  width = 9
                  , tableOutput("teFinalCuratedClass")
                  , fluidRow(
                    column(6, plotOutput("teFinalConsDivergence"))
                    , column(6, plotlyOutput("teFinalConsCoverage"))
                  )
                  , fluidRow(
                    column(6, plotOutput("teFinalConsSelf"))
                    , column(6, plotOutput("teFinalConsStructure"))
                  )
                )
              )
            )#end TE Aid plots for the final library
          )# end of tabPanel for Final lib construction and inspection
        )# end MCHelper tabsetPanel
      )#end of tabItem for MCHelper
      , tabItem(tabName = "teHeliano"
                , h1("Select a genome or library to inspect for Helitron-like TE!")
                , tabsetPanel(
                  id = "helianoTabs"
                  # #############-
                  # ## Heliano Input UI----
                  # #############-
                  , tabPanel(
                    title = "Input data"
                    , DTOutput("helitronData")
                  )
                  # #############-
                  # ## Heliano Run UI----
                  # #############-
                  , tabPanel(
                    title = "HELIANO inspection", value = "helianoRun"
                    , fluidRow(
                      sidebarLayout(
                        sidebarPanel = sidebarPanel(
                          width = 3
                          , column(6, numericInput("helCores", label = "Number of cores", min = 1, max = parallel::detectCores(), value = round(parallel::detectCores()/1.25)))
                          # , column(6, selectizeInput("helBuscoLib"))
                          , actionButton("helianoRun", label = "Run or load HELIANO")
                        )
                        , mainPanel = mainPanel(
                          width = 9
                          , column(6, plotlyOutput("helianoRunLibs"))
                          , column(6, plotlyOutput("helDescrip"))
                        )
                      )
                    )
                    , sidebarLayout(
                      sidebarPanel = sidebarPanel(
                        width = 3
                        , fluidRow(
                          h4("Helitron library under inspection")
                          , verbatimTextOutput("helLib", placeholder = TRUE)
                          , selectizeInput("helManualSeq", label = "Select sequence to inspect", choices = NULL)
                          , verbatimTextOutput("hel80Blast", placeholder = TRUE)
                          , fluidRow(
                            column(4, numericInput("helLeftTrim", "Left trim", value = 0))
                            , column(4, numericInput("helRightTrim", "Right trim", value = 0))
                            , column(4, actionButton("helTrim", label = "Trim seq"))
                          )
                          , fluidRow(
                            column(4, offset = 2, actionButton("helDiscard", label = "Discard seq"))
                            # , column(3, actionButton("helStand", label = "Stand by seq"))
                            , column(4, actionButton("helAnnotate", label = "Save TE"))
                          )
                          , tableOutput("helManualClass")
                          , tableOutput("helManualCoding")
                          , tableOutput("helManualStructure")
                        )
                      )
                      
                      , mainPanel = mainPanel(
                        width = 9
                        # , tableOutput("helManualCuratedClass")
                        , fluidRow(
                          column(6, plotOutput("helConsDivergence"))
                          , column(6, plotlyOutput("helConsCoverage"))
                        )
                        , fluidRow(
                          column(6, plotOutput("helConsSelf"))
                          , column(6, plotOutput("helConsStructure"))
                        )
                      )
                    )
                  )
                )#end of tabsetPanel for Heliano tabItem
      ) # end of tabItem for Heliano
      )#end of tabItems
    ) #end dashboardBody
)#end of dashboardPage


mchelper_server <- function(input, output, session) {
  #Initialize internal objects----
  updateSelectizeInput(session, inputId = "teBuscoLib", choices = list.files("./data/BUSCO_libs", pattern = "ALL.hmm", recursive = TRUE))
  fileNames <- reactiveValues(
    teGenomes = list.files(path = "./data/0_raw", pattern = glob2rx("*a"), recursive = TRUE, full.names = TRUE) %>%
      subset(!grepl(pattern = "RM_", x = ., fixed = TRUE)) #prevent temporal files from RM2
    , teRm2Files = list.files("./data/RM2_output", pattern = "families.fa", recursive = TRUE, full.names = TRUE) %>%
      subset(!grepl(pattern = "RM_", x = ., fixed = TRUE)) #prevent temporal files from RM2
    , teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa")
                       , yes = "./data/db/allDatabases.clustered_rename.fa" #use the growed database
                       , no = "mchelper-ats/db/allDatabases.clustered_rename.fa" #if does not exist, use the included in MCHelper
                       )
  ) #initialize the genome file paths
  teLibs <- reactiveValues()
  # teLibs <- list() #debugging
  teTables <- reactiveValues()
  
  # RM2 output ----
  ## Upload genome ----
  observeEvent(input$submitGenome, {
    req(input$genomeSpecies != "")
    req(input$genomeStrain != "")
    req(input$genomeFile)
    # processGenomeUpload(strain = strain, species = species, shinyInput = input$genomeFile)
    output$submitGenomeLog <- renderText({
      processGenomeUpload(strain = input$genomeStrain, species = input$genomeSpecies, shinyInput = input$genomeFile)
    })
  })
  
  ## Render genomeData table ----
  genomeData <- reactive({
    genomeData <- data.frame(Genome_file = fileNames$teGenomes) %>% 
      mutate(
        Species = Genome_file %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
        , Strain = Genome_file %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
      )
    genomeData
  })
  output$genomeData <- renderDT({
    datatable(
      genomeData() %>% select(Species, Strain, Genome_file)
      , escape = FALSE # Permite HTML en la tabla
      , callback = JS(
        "table.on('click', 'td', function() {",
        "  var row = table.row(this).index();", # Obtener índice de la fila
        "  Shiny.setInputValue('genomeRowClick', row + 1);", # Enviar fila al servidor (1-indexed)
        "});"
      ),
      options = list(autoWidth = TRUE, dom = "t"), 
      selection = "single" # Permitir selección de una sola celda
      , rownames = FALSE
    )
  })
  
  ## Select genomeData ----
  observeEvent(input$genomeRowClick, {
    selectedRow <- input$genomeRowClick
    species <- genomeData()[selectedRow, "Species"]
    strain <- genomeData()[selectedRow, "Strain"]
    # status <- genomeData()[selectedRow, "Status"]
    fileNames$teGenome <- genomeData()[selectedRow, "Genome_file"]
    # selectedRow <- 1
    # species <- genomeData[selectedRow, "Species"]
    # strain <- genomeData[selectedRow, "Strain"]
    # # status <- genomeData[selectedRow, "Status"]
    # fileNames$teGenome <- genomeData[selectedRow, "Genome_file"]
    genomeDir <- fileNames$teGenome %>% strsplit("/", fixed = TRUE) %>% unlist() %>%
      head(5) %>% paste(collapse = "/")
    rm2Dir <- paste("data/RM2_output", species, strain, sep = "/") 
    rm2Log <- paste0(rm2Dir, "/rm2.log")
    dir.create(rm2Dir, recursive = TRUE)
    if(file.exists(rm2Log)){
      rmDir <- list.files(path = genomeDir, include.dirs = TRUE, full.names = TRUE) %>% grep(pattern = "RM_", x = ., value = TRUE, fixed = TRUE)
      if(dir.exists(rmDir)) {
        showModal(modalDialog(
          title = paste0("Repeat Modeler 2 still running for: ", fileNames$teGenome)
          , readLines(rm2Log) %>%
            paste(sep = "\n", collapse = "\n")
        ))
      } else {
        showModal(modalDialog(
          title = "RM2 already executed. Move to MCHelper tab for next step"
          , paste0("Intermediate RM_* folder not existing for genome: ", fileNames$teGenome, " . Either RM2 has ended or it has stopped, please check.")
        ))
      }
    } else {
      system2(
        "/opt/RepeatModeler-2.0.4/BuildDatabase"
        , args = c(
          " -name"
          , paste0(genomeDir, "/", strain)
          , fileNames$teGenome
        )
        # , stdout = rm2Log
        # , stderr = rm2Log
        , wait = TRUE
      )
      system2(
        "cd"
        , args = c(
          genomeDir
          , "&& /opt/RepeatModeler-2.0.4/RepeatModeler -database"
          , strain
          , " -threads ", parallel::detectCores()/2, "-LTRStruct -genomeSampleSizeMax 110MB"
          , "-dir RM2 && mv"
          , paste0(strain, "*")
          , paste0("../../../../", rm2Dir)
          , "&& mv RM*"
          , paste0("../../../../", rm2Dir)
        )
        # , stdout = rm2Log
        # , stderr = rm2Log
        , wait = FALSE)
      file.create(rm2Log)
      showModal(modalDialog(
        title = paste0("Running Repeat Modeler 2 for ", fileNames$teGenome)
      ))
    }
  })
  
  #############-
  # Add BUSCO lib----
  #############-
  
  
  observeEvent(input$teBuscoAdd, {
    buscoFiles <- teBuscoLibs()
    showModal(
      modalDialog(
        title = "Download BUSCO lib",
        
        textInput(inputId = "teBuscoUrl", label = "BUSCO url", placeholder = "https://busco-data.ezlab.org/v5/data/lineages/")
        # req(input$teBuscoUrl)
        # Elemento interactivo para seleccionar archivo
        # , buscoFiles <- teBuscoLibs(input$teBuscoUrl)
        , selectInput("teBuscoFile", "Archivos disponibles:", choices = buscoFiles),
        
        # Botn para ejecutar accin
        actionButton("teDownloadBusco", "Download BUSCO lib")
        
        , verbatimTextOutput("teBuscoLog")
        
        , footer = tagList(
          modalButton("Cerrar") # Botn para cerrar el modal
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
  
  #############-
  # Main for MCHelper pipeline----
  #############-
  
  observeEvent(input$mchTabs, {
    if(input$mchTabs == "mchInput"){
      # #restart the objects
      # fileNames <- list(
      #   teGenomes = list.files(path = "./data/0_raw", pattern = glob2rx("*a"), recursive = TRUE, full.names = TRUE)
      #   , teRm2Files = list.files("./data/RM2_output", pattern = "families.fa", recursive = TRUE, full.names = TRUE)
      # )#initialize the genome file paths

      teLibs <- reactiveValues()

      output$teData <- renderDT({
        data_with_progress <- teData()
        data_with_progress$Status <- lapply(data_with_progress$Status, create_progress_bar)
        datatable(
          data_with_progress %>% dplyr::select(Species, Strain, Genome_file, Raw_lib, Status),
          escape = FALSE, # Permite HTML en la tabla
          callback = JS(
            "table.on('click', 'td', function() {",
            "  var row = table.row(this).index();", # Obtener índice de la fila
            "  Shiny.setInputValue('row_click', row + 1);", # Enviar fila al servidor (1-indexed)
            "});"
          ),
          options = list(autoWidth = TRUE, dom = "t"),
          selection = "single" # Permitir selección de una sola celda
          , rownames = FALSE
        ) %>%
          formatStyle(
            "Status",
            target = "row",
            backgroundColor = styleColorBar(c(0, 100), "#4caf50")
          )
      })
    }
  })
  
  teData <- reactive({
    # rv$teDataRefresh  # React to the trigger value
    data <- data.frame(file_name = fileNames$teRm2Files) %>%
      mutate(
        Species = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
        , Strain = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
        , Raw_lib = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 6) %>% unlist()
        , Genome_file = sapply(Strain, function(s) grep(paste0("/",s, "/"), x = fileNames$teGenomes, value = TRUE, fixed = TRUE)) %>% unlist()
      )
    data$Status <- lapply(1:nrow(data), function(i) getMchStatus(data$Species[i], data$Strain[i], data$Raw_lib[i], outDir = "./data/MCH_output")) %>% unlist()

    data
  })
  
  ## Select TE lib to continue analyzing----
  observeEvent(input$row_click, {
    # req(input$teData_cells_selected)
    # fileNames <- list() #debugging
    # updateSelectizeInput(session, inputId = "teManualSeq", selected = NULL, choices = NULL)
    selectedRow <- input$teData_rows_selected
    species <- teData()[selectedRow, "Species"]
    strain <- teData()[selectedRow, "Strain"]
    status <- teData()[selectedRow, "Status"]
    fileNames$teGenome <- teData()[selectedRow, "Genome_file"]
    fileNames$teRepeatLib <- teData()[selectedRow, "file_name"]
    # selectedRow <- 7 #debugging
    # species <- data[selectedRow, "Species"] #debugging
    # strain <- data[selectedRow, "Strain"] #debugging
    # status <- data[selectedRow, "Status"]#debugging
    # fileNames$teGenome <- data[selectedRow, "Genome_file"] #debugging
    # fileNames$teRepeatLib <- data[selectedRow, "file_name"] #debugging
    # # # #

    fileNames$teOutDir <- paste("./data/MCH_output", species, strain, sep = "/")
    # fileNames$teRepeatLib <- paste("./RM2_output", species, strain, "N2_test-families.fa", sep = "/") #debugging
    teLibs$teRepeatLib <- teReadLib(fileNames$teRepeatLib, libIdentifier = "Raw lib")
    fileNames$teCleanLib <- paste0(fileNames$teOutDir, "/", strain, "-clean_families.fa")
    teLibs$teCleanLib <- teReadLib(fileNames$teCleanLib, libIdentifier = "Clean lib")
    
    fileNames$teAutoCuratedLib <- paste0(fileNames$teOutDir, "/curated_sequences_NR.fa")
    teLibs$teAutoCuratedLib <- teReadLib(fileNames$teAutoCuratedLib, libIdentifier = "Curated sequences")
    
    fileNames$teManualOutDir <- paste0(fileNames$teOutDir,"/1_MI_MCH")
    fileNames$teManualTrimDir <- paste0(fileNames$teManualOutDir, "/trimming")
    fileNames$teCompleteModelsLib <- paste0(fileNames$teManualOutDir, "/complete_models.fa")
    teLibs$teCompleteModelsLib <- teReadLib(fileNames$teCompleteModelsLib, libIdentifier = "Complete models")
    fileNames$teIncompleteModelsLib <- paste0(fileNames$teManualOutDir, "/incomplete_models.fa")
    teLibs$teIncompleteModelsLib <- teReadLib(fileNames$teIncompleteModelsLib, libIdentifier = "Incomplete models")
    # fileNames$teManualSplittedLib <- paste0(fileNames$teManualOutDir, "/splitted_curated_sequences_NR.fa")
    fileNames$teAutoCuratedTmpLib <- paste0(fileNames$teManualOutDir, "/tmp_curated_sequences_NR.fa")
    teLibs$teAutoCuratedTmp <- teReadLib(fileNames$teAutoCuratedTmpLib)
    fileNames$teManualDiscardedLib <- paste0(fileNames$teManualOutDir, "/discarded_sequences.fa")
    
    fileNames$te80Lib <- paste0(fileNames$teManualOutDir, "/complete_808080.fa")
    
    output$teNonCurated <- renderPlotly({
      tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib))#
    })
    # fileNames$te80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080.fa")
    teLibs$te80Lib <- teReadLib(fileNames$te80Lib, libIdentifier = "808080 lib")
    
    fileNames$teNon80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_non808080.fa")
    teLibs$teNon80Lib <- teReadLib(fileNames$teNon80Lib, libIdentifier = "Non 80-80-80 lib")
    fileNames$te80OutDir <- gsub(fileNames$teNon80Lib, pattern = "complete_non808080.fa", replacement = "2_MI_MCH")
    fileNames$teNon80TmpLib <- paste0(fileNames$te80OutDir, "/tmp_non808080.fa")
    fileNames$te80RecovLib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080_recovered.fa")
    teLibs$te80RecovLib <- teReadLib(fileNames$te80RecovLib, libIdentifier = "Complete 808080 recovered")
    fileNames$teStandbyLib <- paste0(fileNames$te80OutDir, "/standby_sequences.fa")
    teLibs$teStandbyLib <- teReadLib(fileNames$teStandbyLib, libIdentifier = "Stand by lib")
    
    fileNames$te80BlastLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "blast808080.log")
    fileNames$te80AssignLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "assign_families.log")
    fileNames$te80MchLog <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "mchelper_manual.log")
    
    fileNames$te70InputDb <- gsub(pattern = "standby_sequences.fa", replacement = "allDatabases.clustered_merged.fa", x = fileNames$teStandbyLib)
    fileNames$te70Lib <- gsub(pattern = "standby_sequences.fa", replacement = "standby_707070.fa", x = fileNames$teStandbyLib)
    teLibs$te70Lib <- teReadLib(fileNames$te70Lib, libIdentifier = "707070 lib")
    fileNames$te70FilterLog <- gsub(fileNames$te70Lib, pattern = "standby_707070.fa", replacement = "707070_filter.log")

    fileNames$teIncompleteNon80 <- gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "incomplete_non808080.fa")
    fileNames$teIncompleteNewfam <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH/incomplete_newfam.fa")
    fileNames$teIncomopleteRecovLib <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "incomplete_808080_recovered.fa")
    teLibs$teIncompleteRecovLib <- teReadLib(fileNames$teIncomopleteRecovLib, libIdentifier = "Incomplete 808080 recovered")
    fileNames$teIncompleteNon80Tmp <- gsub(pattern = "incomplete_newfam.fa", replacement = "tmp_incomplete_non808080.fa", fileNames$teIncompleteNewfam)
    
    fileNames$te70FiltLib <- gsub(pattern = "standby_707070.fa", replacement = "standby_707070_filtered.fa",fileNames$te70Lib)
    teLibs$te70FiltLib <- teReadLib(fileNames$te70FiltLib, libIdentifier = "Standby 707070 filtered")
    
    fileNames$teIncompleteOutDir <- paste0(fileNames$teManualOutDir, "/3_MI_MCH")
    
    fileNames$teFinalMchDir <- paste0(fileNames$teOutDir, "/MCH_final")
    fileNames$teFinalNR <- paste0(fileNames$teFinalMchDir, "/final_curated_NR.fa")
    teLibs$teFinalNR <- teReadLib(fileNames$teFinalNR, libIdentifier = "Final curated TE library")
    
    fileNames$teFinalRenamed <- paste0(fileNames$teOutDir, "/", species, "_", strain, "_curated-TE-library.fa")
    
    updateTabsetPanel(session, inputId = "mchTabs"
                      , selected = ifelse(grepl(as.character(status), x = "1234"), yes = "1234"
                                          , no = ifelse(grepl(as.character(status), x = "56"), yes = "56", no = as.character(status)))
    )
  }, once = FALSE)
  
  ## Upload TE lib data----
  observeEvent(input$teSubmit, {
    req(input$teGenomeFile)
    req(input$teRm2File)
    req(input$teSpecies != "")
    req(input$teStrain != "")
    genomeDir <- paste("./data/0_raw", input$teSpecies, input$teStrain, sep = "/")
    if(dir.exists(genomeDir)){
      showModal(modalDialog(title = "Genome directory already exists, please check species and strain"))
    } else{
      dir.create(genomeDir, recursive = TRUE)
      genomeSrc <- input$teGenomeFile$datapath # Path temporal del archivo subido
      genomeDest <- file.path(genomeDir, input$teGenomeFile$name) # Nuevo path con el nombre original
      file.copy(genomeSrc, genomeDest) # Copiar el archivo al destino
      file.remove(genomeSrc)
      if(tools::file_ext(genomeDest) == "zip") {unzip(genomeDest, exdir = genomeDir)}
    }
    
    rawTeDir <- paste("./data/RM2_output", input$teSpecies, input$teStrain, sep = "/")
    if(dir.exists(rawTeDir)){
      showModal(modalDialog(title = "Raw library already exists, please check species and strain"))
    } else{
      dir.create(rawTeDir, recursive = TRUE)
      rawTeSrc <- input$teRm2File$datapath # Path temporal del archivo subido
      rawTeDest <- file.path(rawTeDir, input$teRm2File$name) # Nuevo path con el nombre original
      file.copy(rawTeSrc, rawTeDest) # Copiar el archivo al destino
      file.remove(rawTeSrc)
    }
    output$teUploadSummary <- renderText({
      paste0("Raw TE library uploaded ", rawTeSrc, " and moved to ", rawTeDest
             , "\n\n"
             , "Genome file uploaded ", genomeSrc, " and moved to ", genomeDest)
    })
  })
  
  
  # 
  
  
  ## 1 Automatic module against clean families  from RM2----
  observeEvent(input$teRestart, {
    cat("Restarting MCHelper pipeline for ", fileNames$teAutoCuratedLib, "----\n")
    showModal(modalDialog(
      title = paste0("Restarting MCHelper pipeline for ", fileNames$teAutoCuratedLib)
    ))
    system2("rm"
            , args = c(
              "-rd"
              , paste0(fileNames$teOutDir, "/*")
            ))
  })
  observeEvent(input$teReset, {
    cat("Removing MI automatic classified models for", fileNames$teAutoCuratedLib, "----\n")
    showModal(modalDialog(
      title = paste0("Removing MI automatic classified models for ", fileNames$teAutoCuratedLib)
    ))
    system2("rm"
            , args = c(
              "-rd"
              , paste0(fileNames$teManualOutDir, "/complete_*")
              , fileNames$teAutoCuratedTmpLib #tmp_curated_sequences_NR.fa
              , fileNames$teManualTrimDir #MCH_output$C.elegans/N2/1_MI_MCH/trimming
              , fileNames$te80OutDir #"MCH_output/Celegans/test/1_MI_MCH/2_MI_MCH/"
              , fileNames$te80AssignLog # "MCH_output/Celegans/test/1_MI_MCH/assign_families.log"
              , fileNames$te80BlastLog #"MCH_output/Celegans/test/1_MI_MCH/blast808080.log"
              , fileNames$te80MchLog #"MCH_output/Celegans/test/1_MI_MCH/mchelper_manual.log")
              , gsub(fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH") # fileNames$teIncompleteDir
              , paste0(fileNames$teManualOutDir, "/*incomplete_*")
              , fileNames$teFinalMchDir
            ))
  })
  observeEvent(input$teAutoModuleRun, {
    cat("Automatic module executing ----\n")
    cat("Using ", fileNames$teMchDb, "as MCH database ----\n")
    fileNames$teAutoMchLog <- paste(fileNames$teOutDir, "mchelper_automatic.log", sep = "/")
    fileNames$teManualMchLog <- gsub(pattern = "automatic", replacement = "manual", x = fileNames$teAutoMchLog)
    if(file.exists(fileNames$teAutoMchLog)){# looks like the automatic module has been run
      cat("Automatic module ran ----\n")
      if(file.exists(fileNames$teAutoCuratedLib)){#if curated sequences library exists
        teLibs$teAutoCuratedLib <- teReadLib(fileNames$teAutoCuratedLib, libIdentifier = "Curated sequences")
        output$teNonCurated <- renderPlotly({
          tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib))
        })
        if(file.exists(fileNames$teManualMchLog)){# if manual module has been executed
          logFile <- readLines(fileNames$teManualMchLog)

          #if MCHelper manual has ended, log file will have a particular string in the last line
          if(logFile[length(logFile)] == "MCHelper with TE-Aid successfully run"){
            output$teManualInputLib <- renderText({fileNames$teAutoCuratedLib})#automatic curated lib under inspection
            if(file.exists(fileNames$teCompleteModelsLib)){
              cat("Esta ejecutando como si existiera la libreria completa----\n")
              teLibs$teAutoCuratedTmp <- Biostrings::readDNAStringSet(fileNames$teAutoCuratedTmpLib)
              updateSelectizeInput(session, inputId = "teManualSeq", choices = names(teLibs$teAutoCuratedTmp))
                    if(length(teLibs$teAutoCuratedTmp) == 0) {
                      showModal(modalDialog(
                        title = "Looks like you already reviewed the automatic curated TE models!!",
                        # div(textOutput(outputId = "teMessage"))
                        paste0("There are no sequences to analyze in selected library: "
                               , gsub(pattern = "curated_sequences_NR.fa", replacement = "1_MI_MCH/tmp_curated_sequences_NR.fa", fileNames$teAutoCuratedLib)
                               , "\nPlease change your input library for Manual Inspection models"
                        )
                      ))
                      updateTabsetPanel(session, inputId = "mchTabs", selected = "56")
                    }
            } else{#if no manual inspection has been done yet
              cat("La libreria temporal automatica se carga por primera vez ----\n")
              teLibs$teAutoCuratedTmp <- Biostrings::readDNAStringSet(fileNames$teAutoCuratedLib)
              # teLibs$teCompleteModelsLib <- Biostrings::DNAStringSet() #initialize complete models set
              # teLibs$teManualSplittedLib <- Biostrings::DNAStringSet()
              # Biostrings::writeXStringSet(teLibs$teManualSplittedLib, filepath = fileNames$teManualSplittedLib, append = FALSE) #append false to ensure a new lib is created
              updateSelectizeInput(session, inputId = "teManualSeq", choices = names(teLibs$teAutoCuratedTmp))
              # input$teManualSeq <- names(teLibs$teAutoCuratedTmp)[1]#for debugging
            }

            # teTables$manualCuratedClassif <- read.table(paste0(fileNames$teManualOutDir, "/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
            # fileNames$te_aidGenomeBnFiles <- list.files(fileNames$teManualOutDir, pattern = "genome.blastn", recursive = TRUE, full.names = TRUE)
            # fileNames$te_aidSelfBnFiles <- list.files(fileNames$teManualOutDir, pattern = "self.blastn", recursive = TRUE, full.names = TRUE)
          } else{#if MCHelper manual has not ended, show a message
            cat("MCHelper automatic module still running---\n", fileNames$teAutoCuratedLib, "\n")#show modeldialog
            showModal(modalDialog(
              title = "Looks like MCHelper Manual module is still running!!",
              paste0("Wait until MCHelper processes: "
                     , fileNames$teAutoCuratedLib
                     , "\n or please change your input library for Manual Inspection models"
              )
            ))
          }
        }
        paste(c("MCHelper automatic seems to have been run\n" #it may be running too
                , readLines(fileNames$teAutoMchLog)), collapse = "\n")
      } else{#automatic module has not ended
        showModal(modalDialog(
          title = "MCHelper automatic seems to be still running"
          , paste("MCHelper automatic log exists but curated sequences library is not found, looks like automatic module has not ended yet. LogFile:", fileNames$teAutoMchLog)
        ))
        paste(c("MCHelper automatic seems to be still running \n"
                , readLines(fileNames$teAutoMchLog)), collapse = "\n")
      }
      #
    } else{#run automatic module
      cat("########\n## Indexing genome ", fileNames$teGenome, "\n########")
      # cat("Creating database index----\n")
      system2(
        "conda"
        , args = c(
          "run -n MCHelper makeblastdb -in"
          , fileNames$teGenome
          , "-dbtype nucl"
        )
      )
      cat("########\n##Running automatic module for ", fileNames$teCleanLib, "\n########")
      system2(
        "conda",
        args = c(
          "run",
          "-n", "MCHelper",
          "--no-capture-output",
          "python3",
          "mchelper-ats/MCHelper.py",
          "-r", "A",
          "-a", "F",
          "--input_type", "fasta",
          "-l", fileNames$teCleanLib,
          "-g", fileNames$teGenome #fileNames$teGenomes[grepl(pattern = strain, x = fileNames$teGenomes)]
          ,"-o", fileNames$teOutDir,
          "-c", "1",
          "-t", input$teAutoModuleCores,
          "-b", paste0("./data/BUSCO_libs/", input$teBuscoLib)
          , "-v", "Y >", fileNames$teAutoMchLog #verbose output to be able to monitor the script
          , "&& conda run -n MCHelper --no-capture-output python3",
          "mchelper-ats/MCHelper.py"
          ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
          , "--input_type", "fasta",
          "-l", fileNames$teAutoCuratedLib,
          "-g", fileNames$teGenome
          , "-o", fileNames$teManualOutDir,
          "-t", input$teAutoModuleCores
          , "-v", "Y > ", fileNames$teManualMchLog
        )
        # , stdout = fileNames$teAutoMchLog
        # , stderr = fileNames$teAutoMchLog
        , wait = FALSE
      )## esto genera el archivo curated_sequences_NR.fa que usaremos para revisar manualmente
    }
    output$teManualStats <- renderTable({
      # teList <- teLibs #debugging
      teList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teList[grep(names(teList), pattern = "Repeat|Clean|Auto", value = TRUE)])#list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib, teLibs$teAutoCuratedTmp)
    }, rownames = TRUE)
  })

  observeEvent(input$teManualSeq, {
    # input$teManualSeq <- names(teLibs$teAutoCuratedTmp)[length(teLibs$teAutoCuratedTmp)] #debugging
    req(input$teManualSeq)
    clickData$click1 <- NULL
    clickData$click2 <- NULL
    teAnnotation <- input$teManualSeq %>% strsplit("#") %>% lapply("[[", 2) %>% unlist()
    updateSelectInput(session, inputId = "teDecision"
                      , selected = teAnnotation)
    seqName <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
    teSeq <- teLibs$teAutoCuratedTmp[input$teManualSeq]

    # input$teDecision <- teAnnotation #for debugging
    # fileNames$te_aidGenomeBnFiles <- list.files(fileNames$teManualOutDir, pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)
    # fileNames$te_aidSelfBnFiles <- list.files(fileNames$teManualOutDir, pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)
    # teTable <- teTables$manualCuratedClassif
    teTable <- read.table(paste0(fileNames$teManualOutDir, "/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
    teTables <- tryCatch({
      list.files(pattern = "denovo", path = fileNames$teManualOutDir, recursive = TRUE, full.names = TRUE) %>%
        grep(pattern = seqName, value = TRUE) %>%
        read.table(sep = "\t", header = TRUE)
    }
    , error = function(e) read.table(paste0(fileNames$teManualOutDir, "/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
    )
    teBlastGenome <- list.files(fileNames$teManualOutDir, pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)
    teBlastSelf <- list.files(fileNames$teManualOutDir, pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)


    updateNumericInput(inputId = "leftTrim", value = 1, min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
    updateNumericInput(inputId = "rightTrim", value = Biostrings::width(teSeq), min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence

    output$teManualCuratedClass <- renderTable({
      teTable %>% subset(Seq_name == seqName) %>% select(Seq_name, length, class, order, sFamily, struct, coding, other, strand)
    })
    output$teManualClass <- renderTable({
      teClassOutput(teTables, seqName)$teInfo
    })
    output$teManualCoding <- renderTable({
      teClassOutput(teTables, seqName)$teCoding
      }, colnames = FALSE
    )
    output$teManualStructure <- renderTable({
      teClassOutput(teTables, seqName)$teStruc
    })


    output$teConsDivergence <- renderPlot({
      teConsDivergencePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
    })
    output$teConsCoverage <- renderPlotly({
      teConsCoveragePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrim, rightTrim = input$rightTrim, source = "A")
    })
    output$teConsSelf <- renderPlot({
      teConsSelfPlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
    })
    output$teConsStructure <- renderPlot({
      teConsStructurePlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
    })

  })

  ######-
  #### Capture for trimming sequences----
  ######-
  clickData <- reactiveValues(
    click1 = NULL, #this should be x=0
    click2 = NULL # this should be x=length(consensus)
  )
    # clickData$click1 <- list(x = 1, y = 2) #debugging
    # clickData$click2 <- list(x = 20, y = 2)
  # Capturar clics del grafico
  observeEvent(event_data("plotly_click", source = "A"), {
    click <- event_data("plotly_click", source = "A")

    if (is.null(clickData$click1)) {
      # Primer clic
      clickData$click1 <- list(x = click$x, y = click$y)
      # Actualiza los valores de los numericInput
      if(is.null(clickData$click2)){#this is if it is the first click
        updateNumericInput(session, "rightTrim", value = max(clickData$click1$x, clickData$click2$x))
      } else{
        updateNumericInput(session, "leftTrim", value = min(clickData$click1$x, clickData$click2$x))
        updateNumericInput(session, "rightTrim", value = max(clickData$click1$x, clickData$click2$x))
      }

      # nulificamos el segundo click para que escuche de nuevo el click
      clickData$click2 <- NULL
      # Actualiza los valores de los numericInput
    } else if (is.null(clickData$click2)) {
      # Segundo clic
      clickData$click2 <- list(x = click$x, y = click$y)
      # nulificamos el primer click para que escuche de nuevo el click
      # Actualiza los valores de los numericInput
      updateNumericInput(session, "rightTrim", value = max(clickData$click1$x, clickData$click2$x))
      updateNumericInput(session, "leftTrim", value = min(clickData$click1$x, clickData$click2$x))
      clickData$click1 <- NULL
    }

  })

  #### Reannotating TE ------
  observeEvent(input$teAnnotate, {#if no change annotation, new annotation == old annotation
    req(length(teLibs$teAutoCuratedTmp) != 0)
    output$teTrimError <- NULL #to remove message of trimming
    seqName <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
    teSeq <- teLibs$teAutoCuratedTmp[input$teManualSeq]
    newAnnotation <- paste(
      seqName 
      , input$teDecision
      , sep = "#"
    )
    #re-naming in manual.v2
    names(teSeq) <- newAnnotation
    # Check if TE has been trimmed and use the same Trim if present
    tryCatch({
      teBlastGenome <- list.files(fileNames$teManualOutDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE)
      trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
        strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
        paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
        read.table(header = TRUE, sep = "\t")
      teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
      teSeq
    }, error = function(e) teSeq)
    if(grepl(pattern = "_inc|_unconfirmed", x = names(teSeq))) {
      #it is an incomplete or unconfirmed model
      cat("Writting incomplete model curated library----\n")
      Biostrings::writeXStringSet(teSeq, file = fileNames$teIncompleteModelsLib, append = TRUE)
      # teLibs$teCompleteModelsLib[newAnnotation] <- NULL
    }else{
      #it is a complete model
      cat("Writting complete model curated library----\n")
      Biostrings::writeXStringSet(teSeq, file = fileNames$teCompleteModelsLib, append = TRUE)
    }

    #remove original seq from automatic annotated lib
    teLibs$teAutoCuratedTmp[input$teManualSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(teLibs$teAutoCuratedTmp, file = fileNames$teAutoCuratedTmpLib)
    clickData$click1 <- NULL
    clickData$click2 <- NULL

    #update the TE seq to analyze
    updateSelectizeInput(session, inputId = "teManualSeq", choices = names(teLibs$teAutoCuratedTmp))

    if(length(teLibs$teAutoCuratedTmp) == 0) {
      updateSelectizeInput(session, inputId = "te80InputLib"
                           , choices = list.files(pattern = "^complete_models.fa", recursive = TRUE, full.names = TRUE)
                           , server = TRUE)
      showModal(modalDialog(
        title = "You finished reviewing the automatic curated TE models!!",
        # div(textOutput(outputId = "teMessage"))
        paste0("There are no more sequences to analyze in selected library: "
               , fileNames$teAutoCuratedTmpLib
               , "\nPlease change your input library for Manual Inspection models"
        )
      ))
      #update to 808080 models tab
      updateTabsetPanel(session, inputId = "mchTabs", selected = "5")
      # file.remove(fileNames$teAutoCuratedTmpLib)
    }
  }, once = FALSE) #eliminate the observe for the re-annotation button

  #### Trim TE ------
  observeEvent(input$teTrim, {
    fileNames$teManualTrimDir <- paste0(fileNames$teManualOutDir, "/trimming")
    if(dir.exists(fileNames$teManualTrimDir)){
      cat(fileNames$teManualTrimDir, " already existing ----\n")
    } else{cat(fileNames$teManualTrimDir, " created directory ---\n"); dir.create(fileNames$teManualTrimDir)}

    # trimming
    # teLibs$teAutoCuratedTmp <- Biostrings::readDNAStringSet(fileNames$teAutoCuratedTmpLib) #debugging
    # input$teManualSeq <- names(teLibs$teAutoCuratedTmp[1])#debugging
    seqName <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
    # teSeq <- teLibs$teAutoCuratedTmp[input$teManualSeq] #we switch to original sequence for being able to trim it again.
    teSeq <- teLibs$teAutoCuratedLib[input$teManualSeq]
    if((input$leftTrim>=1) & (input$rightTrim > input$leftTrim) & (input$rightTrim<=Biostrings::width(teSeq))){#if trimming parameters are ok
      req(length(teLibs$teAutoCuratedTmp) != 0)
      cat("Trimming sequence-----\n")
      teSeq <- subseq(teSeq, start = input$leftTrim, end = input$rightTrim)
      seqFa <- paste0(fileNames$teManualTrimDir, "/", seqName,".fa")
      if(file.exists(seqFa)){
        cat(seqFa, " already trimmed ----\n")
        system(paste0("rm -rd ", seqFa, "*"))}
      Biostrings::writeXStringSet(teSeq, filepath = seqFa, append = FALSE)
      cat("Running MCHelper TE-aid for seq", seqName, " ----\n")
      system2(
        "conda"
        , args = c(
          "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
          ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
          , "--input_type", "fasta",
          "-l", seqFa,
          "-g", fileNames$teGenome
          , "-o", paste0(seqFa, "_MCH"),
          "-t", 1
        )
        , wait = FALSE
      )
      write.table(data.frame(leftTrim = input$leftTrim, rightTrim = input$rightTrim), row.names = FALSE
                  , file = paste0(seqFa, "_trimPositions.tsv"), sep = "\t")
      showModal(modalDialog(
        title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
        , "Please continue with other sequences while MCHelper is running for the trimmed sequence"
      ))
      # move original seq to last position in the temporary library
      teLibs$teAutoCuratedTmp <- moveToLast(teLibs$teAutoCuratedTmp, input$teManualSeq)
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLibs$teAutoCuratedTmp, file = fileNames$teAutoCuratedTmpLib)

      #append the trimmed seq to the temporary library
      # Biostrings::writeXStringSet(teSeq, filepath = fileNames$teAutoCuratedTmpLib, append = TRUE)
      # teLibs$teAutoCuratedTmp <- c(teLibs$teAutoCuratedTmp, teSeq)
      clickData$click1 <- NULL
      clickData$click2 <- NULL
      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teManualSeq", choices = names(teLibs$teAutoCuratedTmp))
      # paste("conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r T --input_type fasta -l"
      #       , seqFa, "-g", fileNames$teGenome, "-o")
    } else{
      cat("Trimming parameters not met----\n")
      output$teTrimError <- renderText("Trimming parameters are not correct. Please check them")
      showModal(modalDialog(
        title = "¡Trimming parameters are not met!",
        "You are trying to trim a sequence larger thant the sequence itself. Please review your trimming parameters and re-trim"
      ))
    }
  })

  #### Discard TE model --------
  observeEvent(input$teDiscard, {
    req(length(teLibs$teAutoCuratedTmp) != 0)
    teSeq <- teLibs$teAutoCuratedTmp[input$teManualSeq]
    cat("Writting discarded library----\n")
    Biostrings::writeXStringSet(teSeq, file = fileNames$teManualDiscardedLib, append = TRUE)
    #remove original seq from automatic annotated lib
    teLibs$teAutoCuratedTmp[input$teManualSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(teLibs$teAutoCuratedTmp, file = fileNames$teAutoCuratedTmpLib)
    updateSelectizeInput(session, inputId = "teManualSeq", choices = names(teLibs$teAutoCuratedTmp))
    if(length(teLibs$teAutoCuratedTmp) == 0) {
      updateSelectizeInput(session, inputId = "te80InputLib"
                           , choices = list.files(pattern = "^complete_models.fa", recursive = TRUE, full.names = TRUE)
                           , server = TRUE)
      showModal(modalDialog(
        title = "You finished reviewing the automatic curated TE models!!",
        # div(textOutput(outputId = "teMessage"))
        paste0("There are no more sequences to analyze in selected library: "
               , fileNames$teAutoCuratedTmpLib
               , "\nPlease change your input library for Manual Inspection models"
        )
      ))
      #update to 808080 models tab
      updateTabsetPanel(session, inputId = "mchTabs", selected = 5)
      # file.remove(fileNames$teAutoCuratedTmpLib)
    }
  })

  output$te80InputLib <- renderText({fileNames$teCompleteModelsLib})
  output$te80InputPlot <- renderPlotly({
    tePlotLib(teLibList = list(teLibs$teAutoCuratedLib, teLibs$teCompleteModelsLib, teLibs$te80Lib))
  })

  ## 3 Blastn 80-80-80 module for complete models ----
  observeEvent(input$te80Restart, {
    cat("Removing 808080 models for", fileNames$teCompleteModelsLib, "----\n")
    showModal(modalDialog(
      title = paste0("Removing 808080 models for ", fileNames$teCompleteModelsLib)
    ))
    system2("rm"
    , args = c(
      "-rd"
      , fileNames$te80OutDir #"MCH_output/Celegans/test/1_MI_MCH/2_MI_MCH/"
      , fileNames$te80AssignLog # "MCH_output/Celegans/test/1_MI_MCH/assign_families.log"
      , fileNames$te80BlastLog #"MCH_output/Celegans/test/1_MI_MCH/blast808080.log"
      , fileNames$te80MchLog #"MCH_output/Celegans/test/1_MI_MCH/mchelper_manual.log")
      , gsub(fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH") # fileNames$teIncompleteDir
    ))
  })
  output$teMchDb <- renderPrint(fileNames$teMchDb)
  observeEvent(input$te80ModuleRun,{
    # req(teLibs$teAutoCuratedTmp)
    if(length(teLibs$teAutoCuratedTmp) != 0){
      showModal(modalDialog(
        title = "Please finish with the Manual Inspection module before proceeding!"
        , paste0("You must have reviewed all the sequences before going to 80-80-80 model. There are still sequences in the curated library to review manually: \n"
                 , fileNames$teAutoCuratedTmpLib
        )
      ))
    } else{#if the curated library has been completely reviewed
      cat("The temporary curated library is empty, executing the 808080 module\n")
  # #
      strain <- fileNames$teCompleteModelsLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist() #"N2" #input$teStrain
  # #     # species <- fileNames$te80InputLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist() #"C. elegans"#input$teSpecies
      fileNames$te80Blast <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_models_vs_allDBs.blast")
      if(file.exists(fileNames$te80BlastLog)){
        #if blast 808080 outputs are present, raise a warning
        warning(paste0("Looks like blast agains TE database has been already executed for library ", fileNames$teCompleteModelsLib, ", please check\n"))
  # #       logFileBlast <- readLines(fileNames$te80BlastLog)
      }else{#if blast 808080 outputs are not present, do the blast
        cat("Performing the blast --------------- \n")
        system2(
          "conda",
          args = c(
            "run"
            , "-n", "MCHelper"
            , "--no-capture-output"
            , "blastn"
            ,"-query", fileNames$teCompleteModelsLib
            ,"-db", fileNames$teMchDb
            , "-num_threads", input$teAutoModuleCores
            , "-outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1"
            , "-out", fileNames$te80Blast
          )
          , stdout = fileNames$te80BlastLog
          , stderr = fileNames$te80BlastLog
          , wait = TRUE
        )
  # #       # conda run -n MCHelper --no-capture-output blastn -query MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/complete_models.fa -db mchelper-ats/db/allDatabases.clustered_rename.fa -num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_vs_allDBs.blast
        cat("Blast successfully run --------------- \n")
  # #       logFileBlast <- fileNames$te80BlastLog
      }

      fileNames$te80Assign <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "")
      if(file.exists(fileNames$te80AssignLog)){
  # #       #if assign_families outputs are present, raise a warning
        warning(paste0("Looks like assign_families has been already executed for library", fileNames$teCompleteModelsLib, ", please check\n"))
  # #       logFileAssign <- readLines(fileNames$te80AssignLog)
      }else{#if assign_families has not been executed, execute it
        cat("Running assign_families --------------- \n")
        system2(
          "conda"
          , args = c(
            "run"
            , "-n", "MCHelper"
            , "--no-capture-output"
            , "python3", "mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
            , "assign_families" #curation toolkit module
            , strain #strainID
            , fileNames$teCompleteModelsLib #complete TE library
            , fileNames$te80Blast #blast result
            , gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete") # output files prefix
          )
          , stdout = fileNames$te80AssignLog
          , stderr = fileNames$te80AssignLog
          , wait = TRUE
        )
  # #       # conda run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py assign_families N2-test MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/complete_models.fa MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_vs_allDBs.blast MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_complete
        cat("Assign families successfully run --------------- \n")
  # #       # system("# copy 808080.fa file to the 808080_recovered.fa") #let's do it in the mchelper curation_toolkit side
  # #       logFileAssign <- readLines(fileNames$te80AssignLog)
      }
  # #
  # #     ### Run MCHelper on non808080.fa

      output$teNon80Lib <- renderText(fileNames$teNon80Lib)
      if(!file.exists(fileNames$te80MchLog)){# if manual module has not run (does the log file exist?), run it
        cat("Running MCHelper in T mode for non808080 sequence, please be patient...\nInput library:", fileNames$teNon80Lib)
        system2(
          "conda"
          , args = c(
            "run",
            "-n", "MCHelper",
            "--no-capture-output",
            "python3",
            "mchelper-ats/MCHelper.py"
            # "-a", "F"
            ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
            , "--input_type", "fasta",
            "-l", fileNames$teNon80Lib
            , "-g", fileNames$teGenome
            , "-o", fileNames$te80OutDir,
            "-t", input$teAutoModuleCores
            , "-v", "Y"
          )
          , stdout = fileNames$te80MchLog
          , stderr = fileNames$te80MchLog
          , wait = FALSE #avoid frozen app while running MCHelper (send process to background)
        )
        cat("MCHelper manual inspection module to background for ", fileNames$teNon80Lib, "----\n")
  # #       logFile80 <- "MCHelper manual inspection module sent to background"
      } else{#looks like the automatic module has been run
        logFile80 <- readLines(fileNames$te80MchLog)
        req(logFile80[length(logFile80)] == "MCHelper with TE-Aid successfully run")
        #   #if manual curation stamp is present
        if(file.exists(fileNames$teNon80TmpLib)){
          cat("There is a temporal stamp for manual curation of incomplete models ----\n")
          teLibs$teNon80TmpLib <- Biostrings::readDNAStringSet(fileNames$teNon80TmpLib)
  # #         # # teLibs$non808080Manual <- Biostrings::readDNAStringSet(gsub(fileNames$te80InputLib, pattern = "complete_models.fa", replacement = "2_MI_MCH/complete_newfam.fa"))
  # #         # teLibs$non808080StandbyLib <- Biostrings::readDNAStringSet(gsub(fileNames$te80InputLib, pattern = "complete_models.fa", replacement = "2_MI_MCH/standby_complete.fa"))
          updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))
          # # input$te80Seq <- names(teLibs$non808080Tmp)[1] #debugging
          if(length(teLibs$teNon80TmpLib) == 0){
            showModal(modalDialog(
              title = "Looks like you already reviewed the non808080 TE models! Moving to 70-70-70 models",
              paste0("There are no sequences to analyze in selected library: "
                     , fileNames$teNon80TmpLib
                     , "\nPlease change your input library for 808080 models"
                     )
              ))
            updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
          }
        }else{#if no manual review has been saved, initialize temporary DNAstringsets
          cat("There is NOT a temporal stamp for manual curation of incomplete models ----\n")
          teLibs$teNon80TmpLib <- Biostrings::readDNAStringSet(fileNames$teNon80Lib)
  # #         teLibs$teStandbyLib <- Biostrings::DNAStringSet()
  # #         Biostrings::writeXStringSet(teLibs$teStandbyLib, filepath = fileNames$teStandbyLib, append = FALSE) #append false to ensure a new file is created
          updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))
        }
        # teTables$te80CuratedClassif <- read.table(paste0(fileNames$te80OutDir,"/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
        # fileNames$te_aid80GenomeBnFiles <- list.files(fileNames$te80OutDir, pattern = "genome.blastn", recursive = TRUE, full.names = TRUE)
        # fileNames$te_aid80SelfBnFiles <- list.files(fileNames$te80OutDir, pattern = "self.blastn", recursive = TRUE, full.names = TRUE)
  # #       logFile80 <- readLines(fileNames$te80MchLog)
        #   if(input$teManualShowLog){paste(c("MCHelper manual TE-aid seems to have been run, please double check it\n", logFile), collapse = "\n") #it may be running too}
        if(length(teLibs$teNon80TmpLib) == 0){
          showModal(modalDialog(
            title = "There are no sequences in the non808080 library, maybe all of them have a good model, congrats!!",
            paste0("You can manually check the non 80-80-80 file:"
                   , fileNames$teNon80Lib
                   , "or even check the complete models library:", fileNames$teCompleteModelsLib
                   , "\nPlease change your complete sequences input library to manually inspect the non 80-80-80 models"
            )
          ))
          updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
        }
      }
    }#end of execute 808080 model

    output$te80Stats <- renderTable({
      # teList <- teLibs #debugging
      teList <- reactiveValuesToList(teLibs)
      teCurationStats(teLibList = teList[grep(names(teList), pattern = "Complete|80Lib|80Tmp|Stand", value = TRUE)])#list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib, teLibs$teAutoCuratedTmp)
    }, rownames = TRUE)
  # #   #
  # #   #
  # #   paste(c("Blast results --------"
  # #           , fileNames$te80BlastLog
  # #           , logFileBlast
  # #           ,"\n\n Assign family results -----"
  # #           , fileNames$te80AssignLog
  # #           , logFileAssign
  # #           , "\n\n MCHelper manual inspection module ----"
  # #           , logFile80
  # #   ), collapse = "\n"
  # #   )
  })#end of run te80Module

  ######-
  #### Plotting non808080 sequences-------
  ######-
  observeEvent(input$te80Seq, {
    # input$te80Seq <- names(teLibs$teNon80TmpLib)[length(teLibs$teNon80TmpLib)] #for debugging
    req(input$te80Seq)
    seqName <- input$te80Seq %>% strsplit("#") %>% unlist() %>% head(1)
    te80Annotation <- input$te80Seq %>% strsplit("#") %>% lapply("[[", 2) %>% unlist()
    updateSelectInput(session, inputId = "te80Decision"
                      , selected = te80Annotation)
    teSeq <- teLibs$teNon80TmpLib[input$te80Seq]
    # input$te80Decision <- teAnnotation #for debugging
    # fileNames$te_aid80GenomeBnFiles <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% tail(1)
    # fileNames$te_aid80SelfBnFiles <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) %>% tail(1)
    teTable <- read.table(paste0(fileNames$te80OutDir,"/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
    teBlastSelf <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE)
    teBlastGenome <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE)


    updateNumericInput(inputId = "leftTrim80", value = 1, min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
    updateNumericInput(inputId = "rightTrim80", value = Biostrings::width(teSeq), max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
    
    output$te80CuratedClass <- renderTable({
      teTable %>% subset(Seq_name == seqName) %>% select(Seq_name, length, class, order, sFamily, struct, coding, other, strand)
    })
    output$te80Class <- renderTable({
      teClassOutput(teTable, seqName)$teInfo
    })
    output$te80Coding <- renderTable({
      teClassOutput(teTable, seqName)$teCoding
      }, colnames = FALSE
    )
    output$te80Structure <- renderTable({
      teClassOutput(teTable, seqName)$teStruc
    })
    output$te80ConsDivergence <- renderPlot({
      teConsDivergencePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrim80, rightTrim = input$rightTrim80)
    })
    output$te80ConsCoverage <- renderPlotly({
      teConsCoveragePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrim80, rightTrim = input$rightTrim80, source = "B")
    })
    output$te80ConsSelf <- renderPlot({
      teConsSelfPlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrim80, rightTrim = input$rightTrim80)
    })
    output$te80ConsStructure <- renderPlot({
      teConsStructurePlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrim80, rightTrim = input$rightTrim80)
    })
  })

    ######-
    #### Capture for trimming sequences-------
    ######-
    clickData2 <- reactiveValues(
      click1 = NULL,
      click2 = NULL
    )
    # clickData$click1 <- list(x = 1, y = 2) #debugging
    # clickData$click2 <- list(x = 20, y = 2) #debugging
    # Capturar clics del grafico
    observeEvent(event_data("plotly_click", source = "B"), {
      click <- event_data("plotly_click", source = "B")

      if (is.null(clickData2$click1)) {
        # Primer clic
        clickData2$click1 <- list(x = click$x, y = click$y)
        # Actualiza los valores de los numericInput
        if(is.null(clickData2$click2)){#this is if it is the first click
          #initially we assign the click to the right trim, just because we need to assign it to any position, if not the plot will not show the line.
          updateNumericInput(session, "rightTrim80", value = max(clickData2$click1$x, clickData2$click2$x))
        } else{
          updateNumericInput(session, "rightTrim80", value = max(clickData2$click1$x, clickData2$click2$x))
          updateNumericInput(session, "leftTrim80", value = min(clickData2$click1$x, clickData2$click2$x))
        }

        # nulificamos el segundo click para que escuche de nuevo el click
        clickData2$click2 <- NULL
        # Actualiza los valores de los numericInput
      } else if (is.null(clickData2$click2)) {
        # Segundo clic
        clickData2$click2 <- list(x = click$x, y = click$y)
        # nulificamos el primer click para que escuche de nuevo el click
        # Actualiza los valores de los numericInput
        updateNumericInput(session, "rightTrim80", value = max(clickData2$click1$x, clickData2$click2$x))
        updateNumericInput(session, "leftTrim80", value = min(clickData2$click1$x, clickData2$click2$x))
        clickData2$click1 <- NULL
      }
    })
    #### Reannotating TE ------
    observeEvent(input$te80Annotate, {#if no change annotation, new annotation == old annotation
      req(length(teLibs$teNon80TmpLib) > 0)
      seqName <- input$te80Seq %>% strsplit("#", fixed = TRUE) %>% lapply(head,1)
      teSeq <- teLibs$teNon80TmpLib[input$te80Seq]
      # input$te80Decision <- "CLASSI/Prueba" # debugging
      newAnnotation <- paste(
        seqName
        , input$te80Decision
        , sep = "#"
      )
  #     #re-naming in manual.v2
      names(teSeq) <- newAnnotation
      
      # Check if TE has been trimmed and use the same Trim if present
      tryCatch({
        teBlastGenome <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE)
        trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
          strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
          paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
          read.table(header = TRUE, sep = "\t")
        teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
        teSeq
      }, error = function(e) teSeq)
      
      #remove original seq from automatic annotated lib
      teLibs$teNon80TmpLib[input$te80Seq] <- NULL
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLibs$teNon80TmpLib, file = fileNames$teNon80TmpLib)
      clickData2$click1 <- NULL
      clickData2$click2 <- NULL

      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))


      if(length(teLibs$teNon80TmpLib) == 0){
        showModal(modalDialog(
          title = "You finished reviewing the non 80-80-80 TE models!!",
          paste0("There are sequences to analyze in selected library: "
                 , fileNames$teNon80TmpLib
                 , "\nPlease change your input library for 80-80-80 models"
          )
        ))
        updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
      }
      updateSelectizeInput(session, inputId = "te70InputLib"
                           , choices = list.files(pattern = "^standby_sequences.fa", recursive = TRUE, full.names = TRUE)
                           , server = TRUE)
    }, once = FALSE) #eliminate the observe for the re-annotation button

    ### Trimming ----
    observeEvent(input$te80Trim, {
      fileNames$te80TrimDir <- paste0(fileNames$te80OutDir, "/trimming")
      if(dir.exists(fileNames$te80TrimDir)){
        cat(fileNames$te80TrimDir, " already existing ----\n")
      } else{cat(fileNames$te80TrimDir, " created directory ---\n"); dir.create(fileNames$te80TrimDir)}

      # trimming
      # input$te80Seq <- names(teLibs$teNon80TmpLib[1])#debugging
      seqName <- input$te80Seq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
      # teSeq <- teLibs$teAutoCuratedTmp[input$te80Seq] #we switch to original sequence for being able to trim it again.
      teSeq <- teLibs$teNon80Lib[input$te80Seq]
      if((input$leftTrim80>=1) & (input$rightTrim80 > input$leftTrim80) & (input$rightTrim80<=Biostrings::width(teSeq))){#if trimming parameters are ok
        req(length(teLibs$teNon80TmpLib) != 0)
        cat("Trimming sequence-----\n")
        teSeq <- subseq(teSeq, start = input$leftTrim80, end = input$rightTrim80)
        seqFa <- paste0(fileNames$te80TrimDir, "/", seqName,".fa")
        if(file.exists(seqFa)){
          cat(seqFa, " already trimmed ----\n")
          system(paste0("rm -rd ", seqFa, "*"))}
        Biostrings::writeXStringSet(teSeq, filepath = seqFa, append = FALSE)
        cat("Running MCHelper TE-aid for seq", seqName, " ----\n")
        system2(
          "conda"
          , args = c(
            "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
            ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
            , "--input_type", "fasta",
            "-l", seqFa,
            "-g", fileNames$teGenome
            , "-o", paste0(seqFa, "_MCH"),
            "-t", 1
          )
          , wait = FALSE
        )
        write.table(data.frame(leftTrim = input$leftTrim80, rightTrim = input$rightTrim80), row.names = FALSE
                    , file = paste0(seqFa, "_trimPositions.tsv"), sep = "\t")
        showModal(modalDialog(
          title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
          , "Please continue with other sequences while MCHelper is running for the trimmed sequence"
        ))
        # move original seq to last position in the temporary library
        teLibs$teNon80TmpLib <- moveToLast(teLibs$teNon80TmpLib, input$te80Seq)
        cat("Writting temporary analyzed library----\n")
        Biostrings::writeXStringSet(teLibs$teNon80TmpLib, file = fileNames$teNon80TmpLib)
        
        clickData2$click1 <- NULL
        clickData2$click2 <- NULL
        #update the TE seq to analyze
        updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))
        
      } else{
        cat("Trimming parameters not met----\n")
        # output$teTrimError <- renderText("Trimming parameters are not correct. Please check them")
        showModal(modalDialog(
          title = "¡Trimming parameters are not met!",
          "You are trying to trim a sequence larger thant the sequence itself. Please review your trimming parameters and re-trim"
        ))
      }
    })


    #### Standby TE model --------
    observeEvent(input$te80Stand, {
      req(length(teLibs$teNon80TmpLib) > 0)
      seqName <- input$te80Seq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
      teSeq <- teLibs$teNon80TmpLib[input$te80Seq]
      #     strain <- input$te80InputLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
      # input$te80Decision <- "CLASSI/Prueba" # debugging
      newAnnotation <- paste(
        seqName
        , input$te80Decision
        , sep = "#"
      )
      names(teSeq) <- newAnnotation
      
      # Check if TE has been trimmed and use the same Trim if present
      tryCatch({
        teBlastGenome <- list.files(fileNames$te80OutDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE)
        trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
          strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
          paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
          read.table(header = TRUE, sep = "\t")
        teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
        teSeq
      }, error = function(e) teSeq)
      
      #remove original seq from automatic annotated lib
      cat("Sending the sequence to stand by model library----- \n")
      Biostrings::writeXStringSet(teSeq, file = fileNames$teStandbyLib, append = TRUE)
      teLibs$teNon80TmpLib[input$te80Seq] <- NULL
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLibs$teNon80TmpLib, file = fileNames$teNon80TmpLib)
      #update clickData
      clickData2$click1 <- NULL
      clickData2$click2 <- NULL

      updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))
      if(length(teLibs$teNon80TmpLib) == 0){
        showModal(modalDialog(
          title = "You finished reviewing the non 80-80-80 TE models!!",
          paste0("There are sequences to analyze in selected library: "
                 , fileNames$teNon80TmpLib
                 , "\nPlease change your input library for 80-80-80 models"
          )
        ))
        updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
      }
      updateSelectizeInput(session, inputId = "te70InputLib"
                           , choices = list.files(pattern = "^standby_sequences.fa", recursive = TRUE, full.names = TRUE)
                           , server = TRUE)
    })

    #### Discard TE model --------
    observeEvent(input$te80Discard, {
      req(length(teLibs$teNon80TmpLib) > 0)
      #remove original seq from automatic annotated lib
      cat("Discarding the sequence and sending it to discarded fasta----- \n")
      Biostrings::writeXStringSet(teLibs$teNon80TmpLib[input$te80Seq], filepath = gsub(fileNames$teNon80TmpLib, pattern = "tmp_non808080.fa", replacement = "discarded_non808080.fa"), append = TRUE)
      teLibs$teNon80TmpLib[input$te80Seq] <- NULL
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLibs$teNon80TmpLib, file = fileNames$teNon80TmpLib)

      updateSelectizeInput(session, inputId = "te80Seq", choices = names(teLibs$teNon80TmpLib))
      if(length(teLibs$teNon80TmpLib) == 0){
        showModal(modalDialog(
          title = "You finished reviewing the non 80-80-80 TE models!!",
          paste0("There are sequences to analyze in selected library: "
                 , fileNames$teNon80TmpLib
                 , "\nPlease change your input library for 80-80-80 models"
          )
        ))
        updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
      }
      })


    ## 4 Blastn 70-70-70 module for complete models ----
    observeEvent(input$te70Restart, {
      system2("rm"
              , args = c(
                "-rd"
                #add all files except the extended database
                , paste0(fileNames$te80OutDir, "/*707070*")
                , fileNames$teStandBlast
              ))
    })
    output$te70InputPlot <- renderPlotly({
      tePlotLib(teLibList = list(teLibs$teStandbyLib, teLibs$te70Lib, teLibs$te70FiltLib))
    })
    output$te70InputLib <- renderText(fileNames$teStandbyLib)

    observeEvent(input$te70ModuleRun,{
      if(length(teLibs$teNon80TmpLib) != 0){
        cat("Please finish with the manual inspection of non 808080 models", fileNames$teNon80TmpLib)
        showModal(modalDialog(
          title = "Please finish with the Manual Inspection of 808080 models before proceeding!"
          , paste0("You must have reviewed all the sequences before going to 70-70-70 model. There are still sequences in the non808080 library to review manually: \n"
                   , gsub(pattern = "standby_complete.fa", replacement = "tmp_non808080.fa", fileNames$te70InputLib)
          )
        ))
      } else{#if the curated library has been completely reviewed
        cat("The temporary curated library is empty, executing the 707070 module\n")
        # #       req(file.exists(fileNames$teStandbyLib))

        fileNames$teStandBlast <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = paste0("standby", "_vs_allDBs.blast"))
        fileNames$teStandBlastLog <- gsub(fileNames$teStandbyLib, pattern = "standby_sequences.fa", replacement = "blast707070.log")

        if(file.exists(fileNames$teStandBlastLog)){
          #if blast 707070 outputs are present, raise a warning
          warning(paste0("Looks like blast agains TE database has been already executed for library ", fileNames$teStandbyLib, ", please check\n"))
          # #         logFileBlast70 <- readLines(fileNames$teStandBlastLog)
        }else{#if blast 707070 outputs are not present, do the blast
          cat("Adding high confidence models to the original database----\nMerging ", fileNames$teMchDb, " with ", fileNames$te80RecovLib)
          system(
            paste0("cat ", fileNames$teMchDb, " "
                   , fileNames$te80RecovLib #gsub(pattern = "2_MI_MCH/standby_complete.fa", replacement = "N2-test_808080_recovered.fa", x = fileNames$te70InputLib)#MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_808080_recovered.fa >,
                   , " > "
                   , fileNames$te70InputDb #"MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/allDatabases.clustered_merged.fa"
            )
          )
          cat("Creating database index----\n")
          system2(
            "conda"
            , args = c(
              "run -n MCHelper makeblastdb -in"
              , fileNames$te70InputDb
              , "-dbtype nucl"
            )
          )
          cat("Performing the blast --------------- \n")
          system2(
            "conda",
            args = c(
              "run"
              , "-n", "MCHelper"
              , "--no-capture-output"
              , "blastn"
              ,"-query", fileNames$teStandbyLib
              ,"-db", fileNames$te70InputDb
              , "-num_threads", input$teAutoModuleCores
              , "-outfmt 6 -qcov_hsp_perc 70 -perc_identity 70 -max_hsps 1"
              , "-out", fileNames$teStandBlast
            )
            , stdout = fileNames$teStandBlastLog
            , stderr = fileNames$teStandBlastLog
            , wait = TRUE
          )
          # conda run -n MCHelper --no-capture-output blastn -query  MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/2_MI_MCH/standby_complete.fa  -db ${species}/curation/complete_models/allDatabases.clustered_rename.fa -num_threads 32 -outfmt 6 -out ${species}/curation/complete_models/${species}_standBy_vs_allDBs.blast -qcov_hsp_perc 70 -perc_identity 70 -max_hsps 1
          #
          cat("Blast successfully run --------------- \n")
          # #         logFileBlast70 <- readLines(fileNames$teStandBlastLog)
        }#end of 707070 blast
        # # #
        #write stand by models with 707070 hits to a fasta file for cross match test
        teTables$teStandBlast <- read.table(file = fileNames$teStandBlast, sep = "\t", comment.char = ""
                                            , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")
        )
        Biostrings::writeXStringSet(teLibs$teStandbyLib[teTables$teStandBlast$qseqid], filepath = fileNames$te70Lib)
        # #
        # #       #run 707070 filtering
        if(file.exists(fileNames$te70FilterLog)){
          warning("Looks like 707070 filtering has been run")
          # #         te70FilterLog <- readLines(fileNames$te70FilterLog)
        } else{
          cat("Running 707070 filtering ------ \n")
          system2(
            "conda"
            , args = c(
              "run -n MCHelper"
              , "python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py 707070_filtering "
              , fileNames$te70Lib #input lib path
              , fileNames$te70FiltLib#output lib path
            )
            , stdout = fileNames$te70FilterLog
            , stderr = fileNames$te70FilterLog
            , wait = TRUE
          )
          te70FilterLog <- readLines(fileNames$te70FilterLog)
        }
      }
      if(file.exists(fileNames$te70FilterLog)) {
        showModal(modalDialog(
          title = "You already run 70-70-70, moving to Incomplete models!"
        ))
        updateTabsetPanel(session, inputId = "mchTabs", selected = "8")
      }
      # #
      # #
      # #     paste(c("Blast results --------"
      # #             , fileNames$teStandBlastLog
      # #             , logFileBlast70
      # #             ,"\n\n Filter 707070 results -----"
      # #             , fileNames$te70FilterLog
      # #             , te70FilterLog
      # #     ), collapse = "\n"
      # #     )
    })#end of run te70Module

    ## 5 Blastn Incomplete module for complete models ----
    observeEvent(input$teIncompleteModuleRestart, {
      #Restart Incomplete Module button
      # IT IS VERY IMPORTANT THAT teLibs object is RESTARTED WHEN CLICKING INTO INPUT DATA TABSETPANEL, IF NOT IT COULD LEAD TO WRITTING WRONGLY LOADED LIBRARIES INTO OTHER SPECIES ENTRIES
      if(req(grepl(pattern = teLibs$teIncompleteModelsLib@metadata$strain, x = fileNames$teIncompleteModelsLib))) {
        cat("Restarting Incomplete Module ----\n")
        system(paste0("rm -rd ", fileNames$teManualOutDir, "/*incomplete*"))
        system(paste("rm -rd", fileNames$teIncompleteOutDir))
        # Re-write incomplete models loaded at inputData selection
        Biostrings::writeXStringSet(teLibs$teIncompleteModelsLib
                                    , filepath = fileNames$teIncompleteModelsLib
                                    , append = FALSE) # to ensure it is newly created
      } else {
        showModal(modalDialog(title = "Please refresh the page before proceeding"))
      }

    })
    output$teIncompleteInputPlot <- renderPlotly({
      tePlotLib(list(teLibs$teAutoCuratedLib, teLibs$teIncompleteModelsLib, teLibs$teIncompleteRecovLib))
    })
    output$teIncompleteNon80InputLib <- renderText(fileNames$teIncompleteNon80)
    output$teIncompleteInputLib <- renderText(fileNames$teIncompleteModelsLib)
    observeEvent(input$teIncompleteModuleRun,{
      strain <- fileNames$teIncompleteModelsLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist() #"N2" #input$teStrain
      fileNames$teIncompleteBlast <- gsub(x = fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "incomplete_models_vs_allDBs.blast")
      fileNames$teIncompleteBlastLog <- gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "blast808080_incomplete.log")
      fileNames$teIncompleteNon80Log <- gsub(fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "mchelper_manual_incomplete.log")
      fileNames$teIncompleteAssignLog <- gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "assign_families_incomplete.log")
      if(length(teLibs$teAutoCuratedTmp) != 0){
        showModal(modalDialog(
          title = "Please finish with the Manual Inspection of Automatic module until before proceeding!"
          , paste0("You must have obtained a high confidence database (80-80-80 models) before going to Incomplete module. There are still sequences in the Complete models\n"
                   , fileNames$teAutoCuratedTmpLib
          )
        ))
        if(!file.exists(fileNames$te70InputDb)){#check that te database 2 has been created and indexed
          showModal(modalDialog(
            title = "Please check that extended TE database has been created and indexed (808080 module)!"
            , paste0("You must have created an extended TE database with high confidence models (80-80-80 models) before going to Incomplete module. I could not find the database: \n"
                     , fileNames$te70InputDb
            )
          ))
        }
      } else{#if the curated library has been completely reviewed
        cat("The temporary curated library is empty, executing the Incomplete module\n")
        # #       req(file.exists(fileNames$teIncompleteModelsLib))
        if(file.exists(fileNames$teIncompleteBlastLog)){
          #if blast Incomplete outputs are present, raise a warning
          warning(paste0("Looks like blast agains TE database has been already executed for library ", fileNames$teIncompleteModelsLib, ", please check\n"))
          # #         logFileBlastIncomplete <- readLines(fileNames$teIncompleteBlastLog)
        }else{#if blast Incomplete outputs are not present, do the blast
          cat("Performing the blast --------------- \n")
          system2(
            "conda",
            args = c(
              "run"
              , "-n", "MCHelper"
              , "--no-capture-output"
              , "blastn"
              ,"-query", fileNames$teIncompleteModelsLib
              ,"-db", fileNames$te70InputDb #is the same input as db for 7070707 models
              , "-num_threads", input$teAutoModuleCores
              , "-outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1"
              , "-out", fileNames$teIncompleteBlast
            )
            , stdout = fileNames$teIncompleteBlastLog
            , stderr = fileNames$teIncompleteBlastLog
            , wait = TRUE
          )
          # conda run -n MCHelper --no-capture-output blastn -query  MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/2_MI_MCH/standby_complete.fa  -db ${species}/curation/complete_models/allDatabases.clustered_rename.fa -num_threads 32 -outfmt 6 -out ${species}/curation/complete_models/${species}_standBy_vs_allDBs.blast -qcov_hsp_perc Incomplete -perc_identity Incomplete -max_hsps 1
          # #
          cat("Blast successfully run --------------- \n")
          showModal(modalDialog(
            title = paste0("Sucessfully blasted ", fileNames$teIncompleteModelsLib, " against ", fileNames$te70InputDb)
          ))
          # #         logFileBlastIncomplete <- readLines(fileNames$teIncompleteBlastLog)
        }#end of Incomplete blast
      }
      # #
      if(file.exists(fileNames$teIncompleteAssignLog)){
        #if assign_families outputs are present, raise a warning
        warning(paste0("Looks like assign_families has been already executed for library", fileNames$te80InputLib, ", please check\n"))
        # #       logFileAssign <- readLines(fileNames$teIncompleteAssignLog)
      }else{#if assign_families has not been executed, execute it
        cat("Running assign_families --------------- \n")
        system2(
          "conda"
          , args = c(
            "run"
            , "-n", "MCHelper"
            , "--no-capture-output"
            , "python3", "mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
            , "assign_families" #curation toolkit module
            , strain #strainID
            , fileNames$teIncompleteModelsLib #complete TE library
            , fileNames$teIncompleteBlast #blast result
            , gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "incomplete") # output files prefix
          )
          , stdout = fileNames$teIncompleteAssignLog
          , stderr = fileNames$teIncompleteAssignLog
          , wait = TRUE
        )
        # conda run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py assign_families N2-test MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/complete_models.fa MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_vs_allDBs.blast MCHelper_automatic/C.elegans/N2-test/1_MI_MCH/N2-test_complete
        cat("Assign families successfully run --------------- \n")
        # #       logFileAssign <- readLines(fileNames$teIncompleteAssignLog)
      }
      # #
      # #     ### Run MCHelper on non808080.fa
      # #
      if(!file.exists(fileNames$teIncompleteNon80Log)){# if manual module has not run (does the log file exist?), run it
        cat("Running MCHelper in T mode for non808080 sequence, please be patient...\nInput library:", fileNames$teIncompleteNon80)
        system2(
          "conda"
          , args = c(
            "run",
            "-n", "MCHelper",
            "--no-capture-output",
            "python3",
            "mchelper-ats/MCHelper.py"
            # "-a", "F"
            ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
            , "--input_type", "fasta",
            "-l", fileNames$teIncompleteNon80
            , "-g", fileNames$teGenome
            , "-o", gsub(fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH"),
            "-t", input$teAutoModuleCores
            , "-v", "Y"
          )
          , stdout = fileNames$teIncompleteNon80Log
          , stderr = fileNames$teIncompleteNon80Log
          , wait = FALSE #avoid frozen app while running MCHelper (send process to background)
        )
        # #       logFileIncomplete <- paste0("Running MCHelper in T mode for library "
        # #                           , fileNames$teIncompleteNon80
        # #                           , ", please be patient...\n")
      } else{#looks like the manual module has been run
        logFileIncomplete <- readLines(fileNames$teIncompleteNon80Log)
        req(logFileIncomplete[length(logFileIncomplete)] == "MCHelper with TE-Aid successfully run")
        # #         #if manual curation stamp is present
        if(file.exists(fileNames$teIncompleteNon80Tmp)){
          cat("A manual curation stamp is present, loading it ---- \n")
          teLibs$teIncompleteNon80Tmp <- teReadLib(fileNames$teIncompleteNon80Tmp)
          updateSelectizeInput(session, inputId = "teIncompleteSeq", choices = names(teLibs$teIncompleteNon80Tmp))
          # # #         # input$teIncompleteSeq <- names(teLibs$non808080IncompleteTmp)[1] #debugging
          if(length(teLibs$teIncompleteNon80Tmp) == 0){
            showModal(modalDialog(
              title = "Looks like you already reviewed the non808080 Incomplete TE models!!",
              paste0("There are no sequences to analyze in selected library: "
                     , fileNames$teIncompleteNon80Tmp
                     , "\nPlease change your input library for 808080 models"
              )
            ))
          }
        } else{#if no manual review has been saved, initialize temporary DNAstringsets
          if(file.exists(fileNames$teIncompleteNon80)){
            cat("A manual curation stamp is NOT present, creating files ---- \n")
            teLibs$teIncompleteNon80Tmp <- Biostrings::readDNAStringSet(fileNames$teIncompleteNon80)
            updateSelectizeInput(session, inputId = "teIncompleteSeq", choices = names(teLibs$teIncompleteNon80Tmp))
          } else {
            showModal(modalDialog(
              title = "Incomplete non 808080 model files not found, skipping manual inspection",
              paste0("You can manually check the non80-80-80 file:"
                     , fileNames$teIncompleteNon80
                     , "or even check the incomplete models library:", fileNames$teIncompleteModelsLib
              )
            ))
            updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
          }
        }
        if(length(teLibs$teIncompleteNon80Tmp) == 0){
          showModal(modalDialog(
            title = "There are no sequences in the non808080 temporal library, looks like you already reviewed this library!!",
            paste0("You can manually check the non80-80-80 file:"
                   , fileNames$teIncompleteNon80
                   , "or even check the incomplete models library:", fileNames$teIncompleteModelsLib
                   , "\nPlease change your complete sequences input library to manually inspect the non 80-80-80 models"
            )
          ))
          updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
        }
      }#end of run 808080 models for incomplete

      output$teIncompleteStats <- renderTable({
        # teList <- teLibs #debugging
        teList <- reactiveValuesToList(teLibs)
        teCurationStats(teLibList = teList[grep(names(teList), pattern = "CuratedLib|Incomplete", value = TRUE)])
      }, rownames = TRUE)
      # # #   #
      # # #   #
      # #     paste(c("Blast results --------"
      # #             , fileNames$teIncompleteBlastLog
      # #             , logFileBlastIncomplete
      # #             ,"\n\n Assign families results -----"
      # #             , fileNames$teIncompleteAssignLog
      # #             , logFileAssign
      # #             , "\n\n MCHelper -T results ----"
      # #             , logFileIncomplete
      # #     ), collapse = "\n"
      # #     )
    })#end of run teIncompleteModule


    ######-
    #### Plotting non808080 sequences----
    ######-

    observeEvent(input$teIncompleteSeq, {
      #Restart click data for Incomplete sequences
      clickDataIncomplete$click1 <- NULL
      clickDataIncomplete$click2 <- NULL
      # input$teIncompleteSeq <- names(teLibs$teIncompleteNon80Tmp)[1] #for debugging
      req(input$teIncompleteSeq)
      teSeq <- teLibs$teIncompleteNon80Tmp[input$teIncompleteSeq]
      seqName <- input$teIncompleteSeq %>% strsplit("#") %>% unlist() %>% head(1)
      teIncompleteAnnotation <- input$teIncompleteSeq %>% strsplit("#") %>% lapply("[[", 2) %>% unlist()
      updateSelectInput(session, inputId = "teIncompleteDecision"
                        , selected = teIncompleteAnnotation)

      updateNumericInput(inputId = "leftTrimIncomplete", value = 1, min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
      updateNumericInput(inputId = "rightTrimIncomplete", value = Biostrings::width(teSeq), min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence

      teTable = read.table(gsub(fileNames$teIncompleteNewfam, pattern = "incomplete_newfam.fa", replacement = "denovoLibTEs_PC.classif"), sep = "\t", header = TRUE) #teTables$teIncompleteCuratedClassif
      teTables <- tryCatch({
        list.files(pattern = "denovo", path = fileNames$teIncompleteOutDir, recursive = TRUE, full.names = TRUE) %>%
          grep(pattern = seqName, value = TRUE) %>%
          read.table(sep = "\t", header = TRUE)
      }
      , error = function(e) read.table(gsub(fileNames$teIncompleteNewfam, pattern = "incomplete_newfam.fa", replacement = "denovoLibTEs_PC.classif"), sep = "\t", header = TRUE) #teTables$teIncompleteCuratedClassif
      )

      teBlastGenome <- list.files(fileNames$teIncompleteOutDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)
      teBlastSelf <- list.files(fileNames$teIncompleteOutDir, pattern = glob2rx(paste0(seqName, "*.fa*self.blast*")), recursive = TRUE, full.names = TRUE) #%>% tail(1)

      output$teIncompleteCuratedClass <- renderTable({
        teTable %>% subset(Seq_name == seqName) %>% select(Seq_name, length, class, order, sFamily, struct, coding, other, strand)
      })

      output$teIncompleteClass <- renderTable({
        teClassOutput(teTables, seqName)$teInfo
      })
      output$teIncompleteCoding <- renderTable({
        teClassOutput(teTables, seqName)$teCoding
        }, colnames = FALSE
      )
      output$teIncompleteStructure <- renderTable({
        teClassOutput(teTables, seqName)$teStruc
      })

      output$teIncompleteConsDivergence <- renderPlot({
        teConsDivergencePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrimIncomplete, rightTrim = input$rightTrimIncomplete)
      })
      output$teIncompleteConsCoverage <- renderPlotly({
        teConsCoveragePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrimIncomplete, rightTrim = input$rightTrimIncomplete, source = "C")
      })
      output$teIncompleteConsSelf <- renderPlot({
        teConsSelfPlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrimIncomplete, rightTrim = input$rightTrimIncomplete)
      })
      output$teIncompleteConsStructure <- renderPlot({
        teConsStructurePlot(seqName, blastFiles = teBlastSelf, leftTrim = input$leftTrimIncomplete, rightTrim = input$rightTrimIncomplete)
      })

    }) #end of observeEvent for Incomplete input sequence

  ######-
  #### Capture for trimming sequences-------
  ######-
  clickDataIncomplete <- reactiveValues(
    click1 = NULL,
    click2 = NULL
  )
  # clickData$click1 <- list(x = 1, y = 2) #debugging
  # clickData$click2 <- list(x = 20, y = 2) #debugging
  # Capturar clics del grafico
  observeEvent(event_data("plotly_click", source = "C"), {
    click <- event_data("plotly_click", source = "C")

    if (is.null(clickDataIncomplete$click1)) {
      # Primer clic
      clickDataIncomplete$click1 <- list(x = click$x, y = click$y)
      # Actualiza los valores de los numericInput
      if(is.null(clickDataIncomplete$click2)){#this is if it is the first click
        #initially we assign the click to the right trim, just because we need to assign it to any position, if not the plot will not show the line.
        updateNumericInput(session, "rightTrimIncomplete", value = max(clickDataIncomplete$click1$x, clickDataIncomplete$click2$x))
      } else{
        updateNumericInput(session, "rightTrimIncomplete", value = max(clickDataIncomplete$click1$x, clickDataIncomplete$click2$x))
        updateNumericInput(session, "leftTrimIncomplete", value = min(clickDataIncomplete$click1$x, clickDataIncomplete$click2$x))
      }

      # nulificamos el segundo click para que escuche de nuevo el click
      clickDataIncomplete$click2 <- NULL
      # Actualiza los valores de los numericInput
    } else if (is.null(clickDataIncomplete$click2)) {
      # Segundo clic
      clickDataIncomplete$click2 <- list(x = click$x, y = click$y)
      # nulificamos el primer click para que escuche de nuevo el click
      # Actualiza los valores de los numericInput
      updateNumericInput(session, "rightTrimIncomplete", value = max(clickDataIncomplete$click1$x, clickDataIncomplete$click2$x))
      updateNumericInput(session, "leftTrimIncomplete", value = min(clickDataIncomplete$click1$x, clickDataIncomplete$click2$x))
      clickDataIncomplete$click1 <- NULL
    }
  })

  #### Trmming TE ------
  observeEvent(input$teIncompleteTrim, {
    fileNames$teIncompleteTrimDir <- paste0(fileNames$teIncompleteOutDir, "/trimming")
    if(dir.exists(fileNames$teIncompleteTrimDir)){
      cat(fileNames$teIncompleteTrimDir, " already existing ----\n")
    } else{cat(fileNames$teIncompleteTrimDir, " created directory ---\n"); dir.create(fileNames$teIncompleteTrimDir)}

    # trimming
    # teLibs$teAutoCuratedTmp <- Biostrings::readDNAStringSet(fileNames$teAutoCuratedTmpLib) #debugging
    # input$teIncompleteSeq <- names(teLibs$teAutoCuratedTmp[1])#debugging
    seqName <- input$teIncompleteSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
    teSeq <- teLibs$teIncompleteModelsLib[input$teIncompleteSeq]
    if((input$leftTrimIncomplete>=1) & (input$rightTrimIncomplete > input$leftTrimIncomplete) & (input$rightTrimIncomplete<=Biostrings::width(teSeq))){#if trimming parameters are ok
      req(length(teLibs$teIncompleteNon80Tmp) != 0)
      cat("Trimming sequence-----\n")
      teSeq <- subseq(teSeq, start = input$leftTrimIncomplete, end = input$rightTrimIncomplete)
      seqFa <- paste0(fileNames$teIncompleteTrimDir, "/", seqName,".fa")
      if(file.exists(seqFa)){
        cat(seqFa, " already trimmed ----\n")
        system(paste0("rm -rd ", seqFa, "*"))
        }
      Biostrings::writeXStringSet(teSeq, filepath = seqFa, append = FALSE)
      cat("Running MCHelper TE-aid for seq", seqName, " ----\n")
      system2(
        "conda"
        , args = c(
          "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
          ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
          , "--input_type", "fasta",
          "-l", seqFa,
          "-g", fileNames$teGenome
          , "-o", paste0(seqFa, "_MCH"),
          "-t", 1
        )
        , wait = FALSE
      )
      write.table(data.frame(leftTrim = input$leftTrimIncomplete, rightTrim = input$rightTrimIncomplete), row.names = FALSE
                  , file = paste0(seqFa, "_trimPositions.tsv"), sep = "\t")
      showModal(modalDialog(
        title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
        , "Please continue with other sequences while MCHelper is running for the trimmed sequence"
      ))
      #move original seq to last position in the temporary library
      teLibs$teIncompleteNon80Tmp <- moveToLast(teLibs$teIncompleteNon80Tmp, input$teIncompleteSeq)
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLibs$teIncompleteNon80Tmp, file = fileNames$teIncompleteNon80Tmp)

      # #append the trimmed seq to the temporary library # NO further need as we keep original sequence in the temporary library
      # Biostrings::writeXStringSet(teSeq, filepath = fileNames$teIncompleteNon80Tmp, append = TRUE)
      # teLibs$teIncompleteNon80Tmp <- c(teLibs$teIncompleteNon80Tmp, teSeq)

      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teIncompleteSeq", choices = names(teLibs$teIncompleteNon80Tmp))
      # paste("conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r T --input_type fasta -l"
      #       , seqFa, "-g", fileNames$teGenome, "-o")
    } else{
      cat("Trimming parameters not met----\n")
      output$teTrimError <- renderText("Trimming parameters are not correct. Please check them")
      showModal(modalDialog(
        title = "¡Trimming parameters are not met!",
        "You are trying to trim a sequence larger thant the sequence itself. Please review your trimming parameters and re-trim"
      ))
    }
  })
  #### Reannotating TE ------
  observeEvent(input$teIncompleteAnnotate, {#if no change annotation, new annotation == old annotation
    req(length(teLibs$teIncompleteNon80Tmp) > 0)
    teSeq <- teLibs$teIncompleteNon80Tmp[input$teIncompleteSeq]
    seqName <- input$teIncompleteSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
    # input$teIncompleteDecision <- "CLASSI/Prueba" # debugging
    newAnnotation <- paste(
      seqName
      , input$teIncompleteDecision
      , sep = "#"
    )
    #     #re-naming in manual.v2
    names(teSeq) <- newAnnotation
    # Check if TE has been trimmed and use the same Trim if present
    tryCatch({
      teBlastGenome <- list.files(fileNames$teIncompleteOutDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE)
      trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
        strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
        paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
        read.table(header = TRUE, sep = "\t")
      teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
      teSeq
    }, error = function(e) teSeq)
    cat("Writting TE into the recovered library -----\n")
    Biostrings::writeXStringSet(teSeq, filepath = fileNames$teIncomopleteRecovLib, append = TRUE)

    cat("Writting TE into the newfamilies library -----\n")
    Biostrings::writeXStringSet(teSeq, filepath = fileNames$teIncompleteNewfam, append = TRUE)

    #remove original seq from temporal annotated lib
    teLibs$teIncompleteNon80Tmp[input$teIncompleteSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(teLibs$teIncompleteNon80Tmp, filepath = fileNames$teIncompleteNon80Tmp, append = FALSE) #append false to ensure we save this file in a destructive way

    #update the TE seq to analyze
    updateSelectizeInput(session, inputId = "teIncompleteSeq", choices = names(teLibs$teIncompleteNon80Tmp))

    if(length(teLibs$teIncompleteNon80Tmp) == 0){
      showModal(modalDialog(
        title = "You finished reviewing the Incomplete non 80-80-80 TE models!!",
        paste0("There are sequences to analyze in selected library: "
               , fileNames$teIncompleteNon80Tmp
               , "\nPlease change your input library for 80-80-80 models"
        )
      ))
      updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
    }
  })

  #### Discard TE model --------
  observeEvent(input$teIncompleteDiscard, {
    req(length(teLibs$teIncompleteNon80Tmp) > 0)
    #remove original seq from automatic annotated lib
    cat("Discarding the sequence and sending it to discarded fasta----- \n")
    Biostrings::writeXStringSet(teLibs$teIncompleteNon80Tmp[input$teIncompleteSeq]
                                , filepath = gsub(fileNames$teIncompleteNon80Tmp, pattern = "tmp_incomplete_non808080.fa", replacement = "discarded_non808080.fa")
                                , append = TRUE)
    teLibs$teIncompleteNon80Tmp[input$teIncompleteSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(teLibs$teIncompleteNon80Tmp, file = fileNames$teIncompleteNon80Tmp)

    updateSelectizeInput(session, inputId = "teIncompleteSeq", choices = names(teLibs$teIncompleteNon80Tmp))
    if(length(teLibs$teIncompleteNon80Tmp) == 0){
      showModal(modalDialog(
        title = "You finished reviewing the Incomplete non 80-80-80 TE models!!",
        paste0("There are sequences to analyze in selected library: "
               , fileNames$teIncompleteNon80Tmp
               , "\nPlease change your input library for 80-80-80 models"
        )
      ))
      updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
    }
  })

  #############-
  ## 6 Final MCHelper module----
  #############-
  ### Plots for automatic comparison----
  output$teFinal <- renderPlotly({
    tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$te80RecovLib, teLibs$te70FiltLib, teLibs$teIncompleteRecovLib, teLibs$teFinalNR), libType = "Final TE libraries to join")
  })
  # #   observeEvent(input$teFinalShowLog, {
  # #     output$debug <- renderUI({
  # #       if(input$teFinalShowLog){
  # #         fluidRow(
  # #           column(6, plotlyOutput("teFinal", height = "120%"))
  # #           , column(6, verbatimTextOutput("teFinalLog"))
  # #         )
  # #       } else {
  # #         plotlyOutput("teFinal", height = "130%")
  # #       }
  # #     })
  # #   })
  # #
    observeEvent(input$teFinalModuleRun, {
  # #     # req(length(teLibs$teRepeatLib) > 0)
  # #     req(fileNames$teRepeatLib)
  # #     strain <- fileNames$teRepeatLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
      if (dir.exists(fileNames$teFinalMchDir)){
        cat(fileNames$teFinalMchDir, " already existing ---- \n")
      } else {dir.create(fileNames$teFinalMchDir); cat(fileNames$teFinalMchDir, " directory created ---- \n")}
      fileNames$teFinalJoinLog <- paste0(x = fileNames$teFinalMchDir, "/join_libraries.log")
      fileNames$teFinalJoin <- paste0(x = fileNames$teFinalMchDir, "/final_curated_R_tmp.fa") #gsub(x = fileNames$teRepeatLib, pattern = "clean-families.fa", replacement = "")
      fileNames$teFinalJoinRename <- paste0(fileNames$teFinalMchDir, "/final_curated_R.fa")
      fileNames$teFinalRenameLog <- paste0(fileNames$teFinalMchDir, "/rename_libraries.log")
      fileNames$teFinalCdhitLog <- paste0(fileNames$teFinalMchDir, "/cd-hit_final.log")
      fileNames$teFinalMchLog <- paste0(fileNames$teFinalMchDir, "/mchelper_manual_final.log")
      # fileNames$teFinalMchDir <- paste0(fileNames$teRepeatLib, "/MCH_final")
  # #     #### Join libraries ----
      if(file.exists(fileNames$teFinalJoinLog)){
        warning("Libraries already joined ----\n")
  # #       joinLog <- readLines(fileNames$teFinalJoinLog)
      }else{
        system2("cat"
                , args = c(fileNames$te80RecovLib, fileNames$te70FiltLib, fileNames$teIncomopleteRecovLib)
                , stdout = fileNames$teFinalJoin
                , stderr = fileNames$teFinalJoinLog
        )
        # paste("cat", fileNames$te80RecovLib, fileNames$te70FiltLib, fileNames$teIncomopleteRecovLib, "> final_curated_R_tmp.fa")
        cat("Join libraries executed ---- \n")
  # #       joinLog <- "Join libraries being executed ---- \n"
      }
  # #
  # #     ### Rename duplicates----
      if(file.exists(fileNames$teFinalRenameLog)){
        warning("Rename duplicates already run ----\n")
  # #       renameLog <- readLines(fileNames$teFinalRenameLog)
      } else{
        system2(
          "conda"
          , args = c(
            "run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
            , "rename_duplicates"
            , fileNames$teFinalJoin
            , fileNames$teFinalJoinRename
          )
          , stdout = fileNames$teFinalRenameLog
          , stderr = fileNames$teFinalRenameLog
        )
        cat("Rename duplicates executed ---- \n")
  # #       renameLog <- "Rename duplicates being executed ----\n"
      }
  # #
  # #     ### CD-hit reduction----
      if(file.exists(fileNames$teFinalCdhitLog)){
        warning("CD hit already run ----\n")
  # #       cdHitLog <- readLines(fileNames$teFinalCdhitLog)
      } else {
        system2(
          "conda"
          , args = c(
            "run -n MCHelper --no-capture-output cd-hit-est"
            ,"-i", fileNames$teFinalJoinRename
            , "-o", fileNames$teFinalNR
            , "-c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -M 0 -d 0"
            , "-T", input$teFinalCores
          )
          , stdout = fileNames$teFinalCdhitLog
          , stderr = fileNames$teFinalCdhitLog
        )
  # #       cdHitLog <- "CD-hit being executed ----\n"
        cat("CD-hit executed ---- \n")
  # #       # cd-hit-est -i ${species}/curation/final_curated_TE_lib_R.fa -o ${species}/curation/final_curated_TE_lib_NR.fa -c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -T 32 -M 0 -d 0
      }
  # #
  # #     ### MCHelper visualization----
      if(file.exists(fileNames$teFinalMchLog)){
        warning("MCHelper manual mode already executed for final TE library ----\n")
        mchLog <- readLines(fileNames$teFinalMchLog)
        if(mchLog[length(mchLog)] == "MCHelper with TE-Aid successfully run"){
          teLibs$teFinalNR <- teReadLib(fileNames$teFinalNR, libIdentifier = "Final curated TE library")
          updateSelectizeInput(session, inputId = "teFinalSeq", choices = names(teLibs$teFinalNR))
          teTables$teFinalCuratedClassif <- read.table(paste0(fileNames$teFinalMchDir, "/denovoLibTEs_PC.classif"), header = TRUE, sep = "\t", comment.char = "")
        } else{
          showModal(modalDialog(
            title = "MCHelper still running for final curated TE library"
            ,"Wait until it finishes"
          ))
        }

      } else {
        cat("Running MCHelper manual inspection for ", fileNames$teFinalNR, "----\n")
        # Reinitialize teIndex for final Manual inspection
        teIndex(1)
        write.table(teIndex(), file = paste0(fileNames$teFinalMchDir, "/last_index.txt"), row.names = FALSE, col.names = FALSE)
        system2(
          "conda",
          args = c(
            "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
            # "-a", "F"
            ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
            , "--input_type", "fasta",
            "-l", fileNames$teFinalNR,
            "-g", fileNames$teGenome
            , "-o", fileNames$teFinalMchDir,
            "-t", input$teFinalCores
            , "-v", "Y"
          )
          , stdout = fileNames$teFinalMchLog
          , stderr = fileNames$teFinalMchLog
          , wait = FALSE #avoid frozen app while running MCHelper (send process to background)
        )
        cat("MCHelper manual inspection module to background for ", fileNames$teAutoCuratedLib, "----\n")
  # #       mchLog <- "MCHelper manual inspection module sent to background"
      }
  # #
      output$teFinalLib <- renderText(fileNames$teFinalNR)


      output$teFinalStats <- renderTable({
        # teList <- teLibs #debugging
        teList <- reactiveValuesToList(teLibs)
        teCurationStats(teLibList = teList[grep(names(teList), pattern = "Repeat|Recov|Filt|Final", value = TRUE)])
      }, rownames = TRUE)
      last_idx <- tryCatch({read.table(paste0(fileNames$teFinalMchDir, "/last_index.txt"))$V1}, error = function(e) 1)
      teIndex(last_idx)
      updateSelectizeInput(session, inputId = "teFinalSeq", choices = names(teLibs$teFinalNR), selected = names(teLibs$teFinalNR)[last_idx])
  # #     output$teFinalLog <- renderText(
  # #       paste(c("Join libraries already run ---\n"
  # #               , joinLog
  # #               , "Rename duplicates already run ----\n"
  # #               , renameLog
  # #               , "CD-hit reduction already run ----\n"
  # #               , cdHitLog
  # #               , "MCHelper TE aid already run ----\n"
  # #               , mchLog
  # #       )
  # #       , collapse = "\n"
  # #       )
  # #     )
    })
  # #
  # #
  # #
    observeEvent(input$teFinalSeq, {
      mchLog <- readLines(fileNames$teFinalMchLog)
      req(mchLog[length(mchLog)] == "MCHelper with TE-Aid successfully run")
      # input$teFinalSeq <- names(teLibs$teFinalNon80Tmp)[1] #for debugging
      # input$teFinalSeq <- "Mariner9_CB#CLASSII/MITE"
      idx <- match(input$teFinalSeq, names(teLibs$teFinalNR))
      if (!is.na(idx)) {
        teIndex(idx)
      }
      req(input$teFinalSeq)
      write.table(teIndex(), file = paste0(fileNames$teFinalMchDir, "/last_index.txt"), row.names = FALSE, col.names = FALSE)
      seqName <- names(teLibs$teFinalNR)[teIndex()] %>% strsplit("#") %>% unlist() %>% head(1)
      teFinalAnnotation <- input$teFinalSeq %>% strsplit("#") %>% lapply("[[", 2) %>% unlist()
      updateSelectInput(session, inputId = "teFinalAnnotation"
                        , selected = teFinalAnnotation)
      # input$teFinalDecision <- teAnnotation #for debugging
      teBlastGenome <- list.files(fileNames$teFinalMchDir, pattern = glob2rx(paste0(seqName, ".fa*genome.blast*")), recursive = TRUE, full.names = TRUE) %>% tail(1)
      teBlastSelf <- list.files(fileNames$teFinalMchDir, pattern = glob2rx(paste0(seqName, ".fa*self.blast*")), recursive = TRUE, full.names = TRUE) %>% tail(1)
      # output$teFinalCuratedClass <- renderTable({
      #   teTables$teFinalCuratedClassif %>% subset(Seq_name == seqName) %>% select(Seq_name, length, class, order, sFamily, struct, coding, other, strand)
      # })
      teTable <- teTables$teFinalCuratedClassif
      output$teFinalClass <- renderTable({
        teClassOutput(teTable, seqName)$teInfo
      })
      output$teFinalCoding <- renderTable({
        teClassOutput(teTable, seqName)$teCoding
        }, colnames = FALSE
      )
      output$teFinalStructure <- renderTable({
        teClassOutput(teTable, seqName)$teStruc
      })

      output$teFinalConsDivergence <- renderPlot({
        teConsDivergencePlot(seqName, blastFiles = teBlastGenome, leftTrim = NULL, rightTrim = NULL)
      })
      output$teFinalConsCoverage <- renderPlotly({
        teConsCoveragePlot(seqName, blastFiles = teBlastGenome, leftTrim = NULL, rightTrim = NULL, source = "D")
      })
      output$teFinalConsSelf <- renderPlot({
        teConsSelfPlot(seqName, blastFiles = teBlastSelf, leftTrim = NULL, rightTrim = NULL)
      })
      output$teFinalConsStructure <- renderPlot({
        teConsStructurePlot(seqName, blastFiles = teBlastSelf, leftTrim = NULL, rightTrim = NULL)
      })
    }) #end of observeEvent for Final input sequence

  teIndex <- reactiveVal(1)
  # "Next" button
  observeEvent(input$teFinalNext, {
    new_idx <- teIndex() + 1
    if (new_idx >= 1 & new_idx <= length(teLibs$teFinalNR)) {
      teIndex(new_idx)
      updateSelectizeInput(session, "teFinalSeq", selected = names(teLibs$teFinalNR)[new_idx])
    }
    write.table(teIndex(), file = paste0(fileNames$teFinalMchDir, "/last_index.txt"), row.names = FALSE, col.names = FALSE)
  })
  # "Previous" button
  observeEvent(input$teFinalPrev, {
    new_idx <- teIndex() - 1
    if (new_idx >= 1) {
      teIndex(new_idx)
      updateSelectizeInput(session, "teFinalSeq", selected = names(teLibs$teFinalNR)[new_idx])
    }
    write.table(teIndex(), file = paste0(fileNames$teFinalMchDir, "/last_index.txt"), row.names = FALSE, col.names = FALSE)
  })
  observeEvent(input$teFinalDiscard, {
    Biostrings::writeXStringSet(teLibs$teFinalNR[input$teFinalSeq], filepath = paste0(fileNames$teFinalMchDir, "/discarded_sequences.fa"), append = TRUE)
    teLibs$teFinalNR[input$teFinalSeq] <- NULL
    Biostrings::writeXStringSet(teLibs$teFinalNR, filepath = fileNames$teFinalNR)
    updateSelectizeInput(session, inputId = "teFinalSeq", selected = names(teLibs$teFinalNR)[teIndex()])
  })
  observeEvent(input$teFinalSave, {
    seqName <- names(teLibs$teFinalNR)[teIndex()] %>% strsplit("#") %>% unlist() %>% head(1)
    newAnnotation <- paste(
      seqName
      , input$teFinalAnnotation
      , sep = "#"
    )
    names(teLibs$teFinalNR)[teIndex()] <- newAnnotation
    Biostrings::writeXStringSet(teLibs$teFinalNR, filepath = fileNames$teFinalNR)
    updateSelectizeInput(session, inputId = "teFinalSeq", selected = newAnnotation, choices = names(teLibs$teFinalNR))
  })


  # #############-
  # ## Adding curated TE lib to DB----
  # #############-

  observeEvent(input$teAddLibToDb, {
    req(length(teLibs$teFinalNR) != 0)
    libLog <- paste0(fileNames$teFinalNR, ".log")
    # if log add db exists, show a modal to prevent adding twice the library
    if(file.exists(libLog)) {
      showModal(modalDialog(
        title = "Curated library already merged to database!"
        , "Be careful not to add same library twice so that curated database is not bigger than needed"
      ))
    } else {
      species <- teLibs$teFinalNR@metadata$species
      strain <- teLibs$teFinalNR@metadata$strain
      showModal(modalDialog(
        title = "Choose your IDs for sequence names"
        , column(6 , textInput(inputId = "teID1", label = "Lib ID 1",placeholder = species))
        , column(6, textInput(inputId = "teID2", label = "Lib ID 2", placeholder = strain))
        , actionButton("teRenameLib", label = "Rename library")
        # , footer = modalButton()
      ))
    }
  })

  observeEvent(input$teRenameLib, {
    # teLibs$teFinalNR <- teReadLib(fileNames$teFinalNR, libIdentifier = "Final curated TE library") #debugging
    libLog <- paste0(fileNames$teFinalNR, ".log")
    if(file.exists(libLog)) {
      showModal(modalDialog(
        title = "Curated library already merged to database!"
        , "Be careful not to add same library twice so that curated database is not bigger than needed"
      ))
    }
    req(!file.exists(libLog))
    species <- teLibs$teFinalNR@metadata$species
    strain <- teLibs$teFinalNR@metadata$strain
    teLog <- paste0(fileNames$teMchDb, ".log")
    teLibRelations <- data.frame(
      seqID = teLibs$teFinalNR %>% names()
      , seqName = teLibs$teFinalNR %>% names() %>% strsplit("#", fixed = TRUE) %>%
          lapply(., head, 1) %>% unlist()
      , teClass = teLibs$teFinalNR %>% names() %>% strsplit("#", fixed = TRUE) %>%
        lapply(., tail, 1) %>% unlist()
    )
    # teLibClassifications <- names(teLibs$teFinalNR) %>% strsplit("/", fixed = TRUE) %>%
    #   lapply(., tail, 1) %>% unlist()
    teClasses <- rep(0, length(teClassification$AppName))
    names(teClasses) <- teClassification$AppName
    teLibRelations$dbName <- character(nrow(teLibRelations))
    # newNames <- character(length(teLibClassifications))
    i <- 0
    for(seqID in teLibRelations$seqID){
      # cat(seqName, "\n")
      teClass <- seqID  %>% strsplit("#", fixed = TRUE) %>%
        lapply(., tail, 1) %>% unlist()
      teClasses[teClass] <- teClasses[teClass] + 1
      i <- i + 1
      newName <- paste(input$teID1, input$teID2
                       , teClass %>% strsplit("/", fixed = TRUE) %>% lapply(., tail, 1) %>% unlist()
                        ,teClasses[teClass], sep = "_" )
      # cat(newName, "\n")
      # newNames[i] <- newName
      teLibRelations$dbName[i] <- newName
    }
    teLibRelations$newNames <- ifelse(grepl("rnd|ltr", x = teLibRelations$seqName)
                                            , yes = paste(teLibRelations$dbName, "newFamily", sep = "--")
                                            , no = teLibRelations$seqName)
    teLibRelations$newIDs <- paste(teLibRelations$newNames, teLibRelations$teClass, sep = "#")
    names(teLibs$teFinalNR) <- teLibRelations$newIDs
    Biostrings::writeXStringSet(teLibs$teFinalNR, filepath = fileNames$teFinalRenamed)
    write.table(teLibRelations, file = paste0(fileNames$teFinalMchDir, "/", species, "_", strain, "_TE-names-relation.tsv")
                , sep = "\t", row.names = FALSE)
    if(fileNames$teMchDb == "mchelper-ats/db/allDatabases.clustered_rename.fa"){#if it is the first library annotated, export the growed database from the container
      cat("This is the first library annotated, copying TE database to user data folder ---- \n")
      dir.create("./data/db", recursive = TRUE)
      file.copy(fileNames$teMchDb, to = "./data/db/allDatabases.clustered_rename.fa") #copy the initial database
      fileNames$teMchDb <- "./data/db/allDatabases.clustered_rename.fa" #change the rv to work properly
    }
    
    # # backup the previous db
    # paste0("gzip -k ", fileNames$teMchDb)
    system2("gzip", args = c("-kf", fileNames$teMchDb))
    fileNames$teMchDbTmp <- paste0(fileNames$teMchDb, "_tmp")
    fileNames$teMchDbRename <- paste0(fileNames$teMchDb, "_rename")
    file.rename(fileNames$teMchDb, fileNames$teMchDbTmp)
    system2("echo", args = c("'Adding curated TE library from", species, strain, "to database"
          , Sys.Date(), "' >>", teLog)
    )
    # # cat the final library to the previous library
    # paste("cat", fileNames$teMchDbTmp, fileNames$teFinalNR, ">", fileNames$teMchDb)
    system2("cat", args = c(fileNames$teMchDbTmp, fileNames$teFinalRenamed, ">", fileNames$teMchDbRename))
    #post processing of the new database:
    ## rename duplicates as MCHelper does
    system2(
      "conda"
      , args = c(
        "run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py"
        , "rename_duplicates"
        , fileNames$teMchDbRename
        , fileNames$teMchDb
      )
      , stdout = fileNames$teLog
      , stderr = fileNames$teLog
    )
    cat("Rename duplicates executed ---- \n")
    # conda run -n MCHelper --no-capture-output python3 ../tools/Curation_toolkit/curation_toolkit.py rename_duplicates allDatabases.clustered_rename.fa allDatabases.clustered_rename.merge.fa
    # # makeblastdb of the merged library
    system2(
      "conda"
      , args = c(
        "run -n MCHelper makeblastdb -in"
        , fileNames$teMchDb
        , "-dbtype nucl >>", teLog
      )
    )

    # # generate a log file to prevent adding the same library twice
    system(paste("echo 'Adding curated TE library from", species, strain, "to database"
          , Sys.Date(), "' >>", libLog)
    )

    ## CD-Hit to reduce redundancy
    # conda run -n MCHelper --no-capture-output cd-hit-est -i allDatabases.clustered_rename.merge.fa -o allDatabases.clustered_rename.merge_clustered.fa -c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -M 0 -d 0 -T 30
  })

  # #############-
  # ## End of MCHelper pipeline----
  # #############-

  # #############-
  # ## RepeatMasker and OneCode ----
  # #############-

  # #############-
  # ## HELIANO ----
  # #############-
  helData <- reactive({
    # fileNames$helFiles <- list.files("./HELIANO", pattern = "NR-clean.fa", recursive = TRUE, full.names = TRUE) #debugging
    data <- data.frame(file_name = fileNames$teGenomes) %>%
      mutate(
        Genome = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
        , Species = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
        , Strain = file_name %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
      )
    # data$Status <- lapply(1:nrow(data), function(i) getMchStatus(data$Species[i], data$Strain[i], data$Raw_lib[i], outDir = "./MCH_output")) %>% unlist()
    data
  })
  output$helitronData <- renderDT({
    data_with_progress <- helData()
    # data_with_progress$Status <- lapply(data_with_progress$Status, create_progress_bar)
    datatable(
      data_with_progress #%>% dplyr::select(Species, Strain, Genome_file, Raw_lib, Status)
      ,
      escape = FALSE, # Permite HTML en la tabla
      callback = JS(
        "table.on('click', 'td', function() {",
        "  var row = table.row(this).index();", # Obtener índice de la fila
        "  Shiny.setInputValue('helRowClick', row + 1);", # Enviar fila al servidor (1-indexed)
        "});"
      ),
      options = list(autoWidth = TRUE, dom = "t"),
      selection = "single" # Permitir selección de una sola celda
      , rownames = FALSE
    ) %>%
      formatStyle(
        "Species",
        target = "row",
        backgroundColor = styleColorBar(c(0, 100), "#4caf50")
      )
  })

  # helLibs <- list() # debugging
  helLibs <- reactiveValues() #initialize helitron libraries

  observeEvent(input$helRowClick, {
    # req(input$teData_cells_selected)
    # fileNames <- list() #debugging
    # selectedRow <- input$helitronData_rows_selected
    selectedRow <- input$helRowClick
    species <- helData()[selectedRow, "Species"]
    strain <- helData()[selectedRow, "Strain"]
    status <- helData()[selectedRow, "Status"]
    fileNames$teGenome <- helData()[selectedRow, "file_name"]
    # showModal(modalDialog(title = "You selected the row", paste(species, strain, fileNames$helRawLib)))
    # selectedRow <- 6 #debugging
    # species <- data[selectedRow, "Species"] #debugging
    # strain <- data[selectedRow, "Strain"] #debugging
    # status <- data[selectedRow, "Status"]#debugging
    # fileNames$teGenome <- data[selectedRow, "file_name"] #debugging
    # # # #

    fileNames$helOutDir <- paste("./HELIANO", species, strain, sep = "/")
    dir.create(paste0("./HELIANO/", species), recursive = TRUE)
    fileNames$teOutDir <- paste("./MCH_output", species, strain, sep = "/")
    fileNames$teFinalRenamed <- paste0(fileNames$teOutDir, "/", species, "_", strain, "_curated-TE-library.fa")
    teLibs$teFinalRenamed <- teReadLib(fileNames$teFinalRenamed, libIdentifier = "Final curated library")

    fileNames$helRawLib <- paste0(fileNames$helOutDir, "/RC.representative.fa")
    fileNames$helMchDir <- paste0(fileNames$helOutDir, "/MCH_manual")
    # # fileNames$teRepeatLib <- paste("./RM2_output", species, strain, "N2_test-families.fa", sep = "/") #debugging
    fileNames$helNRLib <- paste0(fileNames$helOutDir, "/RC.representative_NR.fa")
    helLibs$helNRlib <- teReadLib(fileNames$helNRLib, libIdentifier = "Helitron NR lib")

    fileNames$hel80 <- paste0(fileNames$helOutDir, "/helitron_808080.fa")
    helLibs$hel80 <- teReadLib(fileNames$hel80, libIdentifier = "Helitron 808080")

    fileNames$helRecovLib <- gsub(fileNames$hel80, pattern = "808080.fa", replacement = "808080_recovered.fa")
    helLibs$helRecovLib <- teReadLib(fileNames$helRecovLib, libIdentifier = "Helitron Recovered")

    #
    # fileNames$teCompleteModelsLib <- paste0(fileNames$teManualOutDir, "/complete_models.fa")
    # teLibs$teCompleteModelsLib <- teReadLib(fileNames$teCompleteModelsLib, libIdentifier = "Complete models")
    # fileNames$teIncompleteModelsLib <- paste0(fileNames$teManualOutDir, "/incomplete_models.fa")
    # teLibs$teIncompleteModelsLib <- teReadLib(fileNames$teIncompleteModelsLib, libIdentifier = "Incomplete models")
    # # fileNames$teManualSplittedLib <- paste0(fileNames$teManualOutDir, "/splitted_curated_sequences_NR.fa")
    # fileNames$teAutoCuratedTmpLib <- paste0(fileNames$teManualOutDir, "/tmp_curated_sequences_NR.fa")
    # teLibs$teAutoCuratedTmp <- teReadLib(fileNames$teAutoCuratedTmpLib)
    # fileNames$teManualDiscardedLib <- paste0(fileNames$teManualOutDir, "/discarded_sequences.fa")
    #
    # fileNames$te80Lib <- paste0(fileNames$teManualOutDir, "/complete_808080.fa")
    #
    # output$teNonCurated <- renderPlotly({
    #   tePlotLib(teLibList = list(teLibs$teRepeatLib, teLibs$teCleanLib, teLibs$teAutoCuratedLib))#
    # })
    # # fileNames$te80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080.fa")
    # teLibs$te80Lib <- teReadLib(fileNames$te80Lib, libIdentifier = "808080 lib")
    #
    # fileNames$teNon80Lib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_non808080.fa")
    # fileNames$te80OutDir <- gsub(fileNames$teNon80Lib, pattern = "complete_non808080.fa", replacement = "2_MI_MCH")
    # fileNames$teNon80TmpLib <- paste0(fileNames$te80OutDir, "/tmp_non808080.fa")
    # fileNames$te80RecovLib <- gsub(fileNames$teCompleteModelsLib, pattern = "complete_models.fa", replacement = "complete_808080_recovered.fa")
    # teLibs$te80RecovLib <- teReadLib(fileNames$te80RecovLib, libIdentifier = "Complete 808080 recovered")
    # fileNames$teStandbyLib <- paste0(fileNames$te80OutDir, "/standby_sequences.fa")
    # teLibs$teStandbyLib <- teReadLib(fileNames$teStandbyLib, libIdentifier = "Stand by lib")
    #
    # fileNames$te70InputDb <- gsub(pattern = "standby_sequences.fa", replacement = "allDatabases.clustered_merged.fa", x = fileNames$teStandbyLib)
    # fileNames$te70Lib <- gsub(pattern = "standby_sequences.fa", replacement = "standby_707070.fa", x = fileNames$teStandbyLib)
    # teLibs$te70Lib <- teReadLib(fileNames$te70Lib, libIdentifier = "707070 lib")
    # fileNames$te70FilterLog <- gsub(fileNames$te70Lib, pattern = "standby_707070.fa", replacement = "707070_filter.log")
    #
    # fileNames$teIncompleteNon80 <- gsub(fileNames$teIncompleteModelsLib, pattern = "incomplete_models.fa", replacement = "incomplete_non808080.fa")
    # fileNames$teIncompleteNewfam <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "3_MI_MCH/incomplete_newfam.fa")
    # fileNames$teIncomopleteRecovLib <- gsub(x = fileNames$teIncompleteNon80, pattern = "incomplete_non808080.fa", replacement = "incomplete_808080_recovered.fa")
    # teLibs$teIncompleteRecovLib <- teReadLib(fileNames$teIncomopleteRecovLib, libIdentifier = "Incomplete 808080 recovered")
    # fileNames$teIncompleteNon80Tmp <- gsub(pattern = "incomplete_newfam.fa", replacement = "tmp_incomplete_non808080.fa", fileNames$teIncompleteNewfam)
    #
    # fileNames$te70FiltLib <- gsub(pattern = "standby_707070.fa", replacement = "standby_707070_filtered.fa",fileNames$te70Lib)
    # teLibs$te70FiltLib <- teReadLib(fileNames$te70FiltLib, libIdentifier = "Standby 707070 filtered")
    #
    # fileNames$teIncompleteOutDir <- paste0(fileNames$teManualOutDir, "/3_MI_MCH")
    #

    updateTabsetPanel(session, inputId = "helianoTabs"
                      , selected = "helianoRun"#ifelse(grepl(as.character(status), x = "1234"), yes = "1234"
                                          #, no = ifelse(grepl(as.character(status), x = "56"), yes = "56", no = as.character(status)))
    )
  })


  output$helianoRunLibs <- renderPlotly({
    tePlotLib(teLibList = list(teLibs$teFinalRenamed, helLibs$hel80))
  })


  ## Run HELIANO ----
  observeEvent(input$helianoRun, {
    helLog <- paste0(fileNames$helOutDir, "/heliano_run.log")
    helMch <- paste0(fileNames$helOutDir, "/mchelper-manual.log")
    cdHitLog <- paste0(fileNames$helOutDir, "/cd-hit-est.log")
    fileNames$helBlastOut <- paste0(fileNames$helOutDir, "/hel-NR_vs_allDB-merged.blast")
    strain <- fileNames$helOutDir %>% strsplit("/", fixed = TRUE) %>% unlist() %>% tail(1)
    # Directory ready to run
    if(file.exists(helLog)){
      # Heliano is running or ran
      helLog <- readLines(helLog)
      # helMch <- readLines(helMch)
      if(helLog[length(helLog)] == "HELIANO+MCHelper ran, evaluate Helitrons!") {
        # (input$helManualSeq <- names(helLibs$helNRlib)[14]) #debugging
        output$helLib <- renderPrint(fileNames$helNRLib)
        output$helDescrip <- renderPlotly({
          helBlast <- read.table(fileNames$helBlastOut, sep = "\t", comment.char = "")
          colnames(helBlast)[1:2] <- c("origName", "teName")
          species <- helLibs$hel80@metadata$species
          strain <- helLibs$hel80@metadata$strain
          p <- data.frame(
            seqId = names(helLibs$helNRlib)
            , width = helLibs$helNRlib %>% width()
          ) %>% mutate(class = ifelse(grepl(pattern = "_nonauto_", x = seqId, fixed = TRUE)
                                      , yes = "Non autonomous", no = "Autonomous")
                       , homology = ifelse(seqId %in% helBlast$origName, yes = "Homology", no = "No homology")
          ) %>%
            ggplot() + theme_classic() +
            geom_density(aes(x = width, fill = class), alpha = 0.4) +
            facet_wrap(~homology) +
            scale_fill_discrete(name = "Helitron type") +
            scale_x_continuous(transform = "log2", name = "TE length (log2(bp))") +
            labs(x = "TE length (bp)", y = "Density", title = paste(species, strain, sep = "--")) +
            theme(plot.title = element_text(hjust = 0.5))
          ggplotly(p) %>% layout(legend = list(orientation = 'v', x = 0.4, y = 1))
        })
        fileNames$helNRLibTmp <- gsub(x = fileNames$helNRLib, pattern = "NR.fa", replacement = "tmp_NR.fa")
        # #         if manual curation stamp is present
        if(file.exists(fileNames$helNRLibTmp)){
          cat("A manual curation stamp is present, loading it ---- \n")
          helLibs$helNRLibTmp <- teReadLib(fileNames$helNRLibTmp)
          updateSelectizeInput(session, inputId = "helManualSeq", choices = names(helLibs$helNRLibTmp))
          # input$helManualSeq <- names(helLibs$helNRLibTmp)[1] #debugging
          if(length(helLibs$helNRLibTmp) == 0){
            showModal(modalDialog(
              title = "Looks like you already reviewed the Helitron models!!",
              paste0("There are no sequences to analyze in selected library: "
                     , fileNames$helNRLibTmp
              )
            ))
          }
        } else{#if no manual review has been saved, initialize temporary DNAstringsets
          cat("A manual curation stamp is NOT present, creating files ---- \n")
          helLibs$helNRLibTmp <- Biostrings::readDNAStringSet(fileNames$helNRLib)
          updateSelectizeInput(session, inputId = "helManualSeq", choices = names(helLibs$helNRLibTmp))
        }
      } else {
        showModal(modalDialog(
          title = "HELIANO is still running"
        ))
      }
      # cat("Heliano is running")
    } else {
      #check chromosome names
      system(paste0("sed -i 's/|/-/g' ",  fileNames$teGenome))
      # Run Heliano
      cat("Running heliano ----\n")
      system2(
        "conda"
        , args = c(
          "run -n HELIANO --no-capture-output heliano"
          , "-g", fileNames$teGenome
          , "-o", fileNames$helOutDir
          , "-n", input$helCores
          , "> tmpLog 2>&1 && mv tmpLog", helLog
          , "&& echo 'HELIANO successfully ran, running CD-hit ----\n'"
          , "&& conda run -n MCHelper --no-capture-output cd-hit-est -i", fileNames$helRawLib
          , "-o", fileNames$helNRLib, "-c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -M 0 -d 0 >", cdHitLog
          , "2>&1"
          , "&& echo 'CD-hit successfully ran, running MCHelper ----\n'"
          , "&& sed -i '/^>/ s@$@#CLASSII/HELITRON@g'", fileNames$helNRLib #need to add classification for MCHelper
          , "&& conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r T"
          # sed '/^>/ s/$/#Unclassified/' HELIANO/C.elegans/N2/RC.representative.fa > HELIANO/C.elegans/N2/RC.representative-clean.fa
          , "--input_type fasta"
          , "-l", fileNames$helNRLib
          , "-g", fileNames$teGenome
          , "-o", fileNames$helMchDir
          , "-t", input$helCores
          , "-v Y >", helMch, " 2>&1"
          , "&& echo 'MCHelper successfully ran, running 808080 blast against TE database ----\n'"
          # , "&& conda run -n MCHelper makeblastdb -in", fileNames$teFinalRenamed, "-dbtype nucl"
          , "&& conda run -n MCHelper blastn -query", fileNames$helNRLib
          , "-db", fileNames$teMchDb
          , "-num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1"
          , "-out", fileNames$helBlastOut
          , "&& echo '808080 blast successfully ran, running assign_families ----\n'"
          , "&& conda run -n MCHelper --no-capture-output python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py assign_families"
          , strain #strainID
          , fileNames$helNRLib #complete Helitron library
          , fileNames$helBlastOut #blast result
          , paste0(fileNames$helOutDir, "/helitron") # output files prefix
          , "&& echo 'assign_families successfully ran, time to evaluate Helitrons --------------- \n'"
          , "&& echo 'HELIANO+MCHelper ran, evaluate Helitrons!' >>", helLog
          , "&& rm", fileNames$helRecovLib
        )
        # , stdout = "./HELIANO/C.elegans/N2_heliano.log"# helLog
        # , stderr = "./HELIANO/C.elegans/N2_heliano.log"# helLog
        , wait = FALSE
      )
      # conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r T --input_type fasta -l HELIANO/C.elegans/N2/RC.representative_NR-clean.fa -g 0_raw/C.elegans/N2/GCF_000002985.6_WBcel235_genomic.fna -o HELIANO/C.elegans/N2/MCH_manual -c 1 -t 20 -b BUSCO_libs/nematoda_odb10_ALL.hmm -v Y &> HELIANO/C.elegans/N2_mchelper-manual.log &
    }
  })

  ## Plot Helitron structures ----
  observeEvent(input$helManualSeq, {
    # (input$helManualSeq <- names(helLibs$helNRlib)[14]) # debugging
    req(input$helManualSeq)
    seqName <- input$helManualSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
    helAnnot <- input$helManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 2) %>% unlist()
    helBlastGenome <- list.files(fileNames$helMchDir, pattern = paste0(seqName,".fa.genome.blastn"), recursive = TRUE, full.names = TRUE)
    helBlastSelf <- list.files(fileNames$helMchDir, pattern = paste0(seqName,".fa.self.blastn"), recursive = TRUE, full.names = TRUE)

    teTable <- tryCatch({
      list.files(pattern = "denovo", path = fileNames$helMchDir, recursive = TRUE, full.names = TRUE) %>%
        grep(pattern = seqName, value = TRUE) %>%
        read.table(sep = "\t", header = TRUE)
    }
    , error = function(e) read.table(paste0(fileNames$helMchDir, "/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE) #teTables$teIncompleteCuratedClassif
    )
    output$hel80Blast <- renderText({
      helBlast <- read.table(fileNames$helBlastOut, sep = "\t", comment.char = "")
      colnames(helBlast)[1:2] <- c("origName", "teName")
      ifelse(input$helManualSeq %in% helBlast$origName, yes = "Homology detected!!", no = "NO homology detected")
    })
    output$helManualClass <- renderTable({
      teClassOutput(teTable, seqName)$teInfo
    })
    output$helManualCoding <- renderTable({
      teClassOutput(teTable, seqName)$teCoding
      }, colnames = FALSE
    )
    output$helManualStructure <- renderTable({
      teClassOutput(teTable, seqName)$teStruc
    })

    clickData <- reactiveValues(click1 = NULL,click2 = NULL) #restart clickEvents
    updateNumericInput(session, inputId = "helRightTrim", value = Biostrings::width(helLibs$helNRlib[input$helManualSeq]), min = 1, max = Biostrings::width(helLibs$helNRlib[input$helManualSeq]))
    updateNumericInput(session, inputId = "helLeftTrim", value = 1, min = 1, max = Biostrings::width(helLibs$helNRlib[input$helManualSeq]))

    output$helConsDivergence <- renderPlot({
      teConsDivergencePlot(seqName, blastFiles = helBlastGenome, leftTrim = input$helLeftTrim, rightTrim = input$helRightTrim)
    })
    output$helConsCoverage <- renderPlotly({
      teConsCoveragePlot(seqName, blastFiles = helBlastGenome, leftTrim = input$helLeftTrim, rightTrim = input$helRightTrim, source = "helCons")
    })
    output$helConsSelf <- renderPlot({
      teConsSelfPlot(seqName, blastFiles = helBlastSelf, leftTrim = input$helLeftTrim, rightTrim = input$helRightTrim)
    })
    output$helConsStructure <- renderPlot({
      teConsStructurePlot(seqName, blastFiles = helBlastSelf, leftTrim = input$helLeftTrim, rightTrim = input$helRightTrim)
    })

  })

  ######-
  #### Capture for trimming sequences-------
  ######-
  clickData <- reactiveValues(
    click1 = NULL,
    click2 = NULL
  )
  # clickData$click1 <- list(x = 1, y = 2) #debugging
  # clickData$click2 <- list(x = 20, y = 2) #debugging
  # Capturar clics del grafico
  observeEvent(event_data("plotly_click", source = "helCons"), {
    click <- event_data("plotly_click", source = "helCons")

    if (is.null(clickData$click1)) {
      # Primer clic
      clickData$click1 <- list(x = click$x, y = click$y)
      # Actualiza los valores de los numericInput
      if(is.null(clickData$click2)){#this is if it is the first click
        #initially we assign the click to the right trim, just because we need to assign it to any position, if not the plot will not show the line.
        updateNumericInput(session, "helRightTrim", value = max(clickData$click1$x, clickData$click2$x))
      } else{
        updateNumericInput(session, "helRightTrim", value = max(clickData$click1$x, clickData$click2$x))
        updateNumericInput(session, "helLeftTrim", value = min(clickData$click1$x, clickData$click2$x))
      }

      # nulificamos el segundo click para que escuche de nuevo el click
      clickData$click2 <- NULL
      # Actualiza los valores de los numericInput
    } else if (is.null(clickData$click2)) {
      # Segundo clic
      clickData$click2 <- list(x = click$x, y = click$y)
      # nulificamos el primer click para que escuche de nuevo el click
      # Actualiza los valores de los numericInput
      updateNumericInput(session, "helRightTrim", value = max(clickData$click1$x, clickData$click2$x))
      updateNumericInput(session, "helLeftTrim", value = min(clickData$click1$x, clickData$click2$x))
      clickData$click1 <- NULL
    }
  })

  ## Trmming TE ------
  observeEvent(input$helTrim, {
    fileNames$helTrimDir <- paste0(fileNames$helMchDir, "/trimming")
    if(dir.exists(fileNames$helTrimDir)){
      cat(fileNames$helTrimDir, " already existing ----\n")
    } else{cat(fileNames$helTrimDir, " created directory ---\n"); dir.create(fileNames$helTrimDir)}

    # trimming
    # helLibs$helNRlibTmp <- Biostrings::readDNAStringSet(fileNames$helNRLibTmp) #debugging
    # input$helManualSeq <- names(helLibs$helNRLibTmp)[1]#debugging
    seqName <- input$helManualSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
    teSeq <- helLibs$helNRlib[input$helManualSeq]
    if((input$helLeftTrim>=1) & (input$helRightTrim > input$helLeftTrim) & (input$helRightTrim<=Biostrings::width(teSeq))){#if trimming parameters are ok
      req(length(helLibs$helNRlib) != 0)
      cat("Trimming sequence-----\n")
      teSeq <- subseq(teSeq, start = input$helLeftTrim, end = input$helRightTrim)
      seqFa <- paste0(fileNames$helTrimDir, "/", seqName,".fa")
      if(file.exists(seqFa)){
        cat(seqFa, " already trimmed ----\n")
        system(paste0("rm -rd ", seqFa, "*"))
      }
      Biostrings::writeXStringSet(teSeq, filepath = seqFa, append = FALSE)
      cat("Running MCHelper TE-aid for seq", seqName, " ----\n")
      system2(
        "conda"
        , args = c(
          "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
          ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
          , "--input_type", "fasta",
          "-l", seqFa,
          "-g", fileNames$teGenome
          , "-o", paste0(seqFa, "_MCH"),
          "-t", 1
        )
        , wait = FALSE
      )
      write.table(data.frame(leftTrim = input$helLeftTrim, rightTrim = input$helRightTrim), row.names = FALSE
                  , file = paste0(seqFa, "_trimPositions.tsv"), sep = "\t")
      showModal(modalDialog(
        title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
        , "Please continue with other sequences while MCHelper is running for the trimmed sequence"
      ))
      #move original seq to last position in the temporary library
      helLibs$helNRLibTmp <- moveToLast(helLibs$helNRLibTmp, input$helManualSeq)
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(helLibs$helNRLibTmp, file = fileNames$helNRLibTmp)

      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "helManualSeq", choices = names(helLibs$helNRLibTmp))
    } else{
      cat("Trimming parameters not met----\n")
      output$teTrimError <- renderText("Trimming parameters are not correct. Please check them")
      showModal(modalDialog(
        title = "¡Trimming parameters are not met!",
        "You are trying to trim a sequence larger thant the sequence itself. Please review your trimming parameters and re-trim"
      ))
    }
  })

  ## Reannotating TE ----
  observeEvent(input$helAnnotate, {#if no change annotation, new annotation == old annotation
    req(length(helLibs$helNRLibTmp) > 0)
    teSeq <- helLibs$helNRLibTmp[input$helManualSeq]
    seqName <- input$helManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
    # Check if TE has been trimmed and use the same Trim if present
    tryCatch({
      teBlastGenome <- list.files(fileNames$helMchDir, pattern = glob2rx(paste0(seqName, "*.fa*genome.blast*")), recursive = TRUE, full.names = TRUE)
      trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
        strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
        paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
        read.table(header = TRUE, sep = "\t")
      teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
      teSeq
    }, error = function(e) teSeq)

    cat("Writting TE into the recovered library -----\n")
    Biostrings::writeXStringSet(teSeq, filepath = fileNames$helRecovLib, append = TRUE)

    #remove original seq from temporal annotated lib
    helLibs$helNRLibTmp[input$helManualSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(helLibs$helNRLibTmp, filepath = fileNames$helNRLibTmp, append = FALSE) #append false to ensure we save this file in a destructive way

    #update the TE seq to analyze
    updateSelectizeInput(session, inputId = "helManualSeq", choices = names(helLibs$helNRLibTmp))

    if(length(helLibs$helNRLibTmp) == 0){
      showModal(modalDialog(
        title = "You finished reviewing the Helitron TE models!!",
        paste0("There are sequences to analyze in selected library: "
               , fileNames$helNRLibTmp
        )
      ))
      # updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
    }
  })

  ## Discard TE model --------
  observeEvent(input$helDiscard, {
    req(length(helLibs$helNRLibTmp) > 0)
    #remove original seq from automatic annotated lib
    cat("Discarding the sequence and sending it to discarded fasta----- \n")
    Biostrings::writeXStringSet(helLibs$helNRLibTmp[input$helManualSeq]
                                , filepath = gsub(fileNames$helNRLibTmp, pattern = "tmp_NR.fa", replacement = "discarded_NR.fa")
                                , append = TRUE)
    helLibs$helNRLibTmp[input$helManualSeq] <- NULL
    cat("Writting temporary analyzed library----\n")
    Biostrings::writeXStringSet(helLibs$helNRLibTmp, file = fileNames$helNRLibTmp)

    updateSelectizeInput(session, inputId = "helManualSeq", choices = names(helLibs$helNRLibTmp))
    if(length(helLibs$helNRLibTmp) == 0){
      showModal(modalDialog(
        title = "You finished reviewing the Helitron TE models!!",
        paste0("There are sequences to analyze in selected library: "
               , fileNames$helNRLibTmp
        )
      ))
      # updateTabsetPanel(session, inputId = "mchTabs", selected = "9")
    }
  })

  # mkdir -p HELIANO/C.elegans
  # conda run -n HELIANO --no-capture-output heliano -g 0_raw/C.elegans/N2/GCF_000002985.6_WBcel235_genomic.fna -o HELIANO/C.elegans/N2/ &> HELIANO/C.elegans/N2_heliano.log &
  # conda run -n HELIANO --no-capture-output heliano -g 0_raw/C.briggsae/VX34/GCA_022453885-chromosomes.fasta -o HELIANO/C.briggsae/VX34/ &> HELIANO/C.briggsae/VX34_heliano.log &
  # conda run -n MCHelper --no-capture-output cd-hit-est -i HELIANO/C.elegans/N2/RC.representative.fa -o HELIANO/C.elegans/N2/RC.representative_NR.fa -c 0.95 -aS 0.98 -G 0 -g 1 -b 500 -M 0 -d 0 &> HELIANO/C.elegans/N2/cd-hit-est.log
  # cp MCHelper/C.elegans/N2/MCH_final/final_curated_NR.fa HELIANO/C.elegans/N2/
  # "conda run -n MCHelper makeblastdb -in HELIANO/C.elegans/N2/final_curated_NR.fa -dbtype nucl"
  # conda run -n MCHelper --no-capture-output blastn -query HELIANO/C.elegans/N2/RC.representative_NR.fa -db HELIANO/C.elegans/N2/final_curated_NR.fa -num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out HELIANO/C.elegans/N2/hel-NR_vs_final-curated-NR.blast
  # conda run -n MCHelper --no-capture-output blastn -query HELIANO/C.elegans/N2/RC.representative_NR.fa -db MCHelper/C.elegans/N2/1_MI_MCH/2_MI_MCH/allDatabases.clustered_merged.fa -num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out HELIANO/C.elegans/N2/hel-NR_vs_allDB-merged.blast
  # cat mchelper-ats/db/allDatabases.clustered_rename.fa HELIANO/C.elegans/N2/final_curated_NR.fa > HELIANO/C.elegans/N2/allDatabases_final-NR_merged.fa
  # conda run -n MCHelper --no-capture-output makeblastdb -in HELIANO/C.elegans/N2/allDatabases_final-NR_merged.fa -dbtype nucl
  # conda run -n MCHelper --no-capture-output blastn -query HELIANO/C.elegans/N2/RC.representative_NR.fa -db HELIANO/C.elegans/N2/allDatabases_final-NR_merged.fa -num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out HELIANO/C.elegans/N2/hel-NR_vs_allDB-final.blast
  # conda run -n MCHelper --no-capture-output blastn -query HELIANO/C.elegans/N2/RC.representative_NR.fa -db mchelper-ats/db/allDatabases.clustered_rename.fa -num_threads 32 -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out HELIANO/C.elegans/N2/hel-NR_vs_allDB.blast
  # sed '/^>/ s/$/#Unclassified/' HELIANO/C.elegans/N2/RC.representative.fa > HELIANO/C.elegans/N2/RC.representative-clean.fa
  # conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r A -a F --input_type fasta -l HELIANO/C.elegans/N2/RC.representative-clean.fa -g 0_raw/C.elegans/N2/GCF_000002985.6_WBcel235_genomic.fna -o HELIANO/C.elegans/N2/MCH_auto -c 1 -t 20 -b BUSCO_libs/nematoda_odb10_ALL.hmm -v Y &> HELIANO/C.elegans/N2_mchelper-automatic.log &
  # previous command results in 13 sequences curated automatically, 11 classified as HELITRON, 1 as LTR and 1 as TIR. I am not sure if MCHelper automatic is a good aproach as it removes too many sequences
  # conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r A -a F --input_type fasta -l HELIANO/C.elegans/N2/RC.representative-clean.fa -g 0_raw/C.elegans/N2/GCF_000002985.6_WBcel235_genomic.fna -o HELIANO/C.elegans/N2/MCH_auto -c 1 -t 20 -b BUSCO_libs/nematoda_odb10_ALL.hmm -v Y &> HELIANO/C.elegans/N2_mchelper-automatic.log &
  # sed '/^>/ s/$/#Unclassified/' HELIANO/C.elegans/N2/RC.representative_NR.fa > HELIANO/C.elegans/N2/RC.representative_NR-clean.fa
  # conda run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py -r T --input_type fasta -l HELIANO/C.elegans/N2/RC.representative_NR-clean.fa -g 0_raw/C.elegans/N2/GCF_000002985.6_WBcel235_genomic.fna -o HELIANO/C.elegans/N2/MCH_manual -c 1 -t 20 -b BUSCO_libs/nematoda_odb10_ALL.hmm -v Y &> HELIANO/C.elegans/N2_mchelper-manual.log &
}


# Run App ----

shinyApp(
  ui = mchelper_ui,
  server = mchelper_server, options = list(host="0.0.0.0", port = 3001)
)


