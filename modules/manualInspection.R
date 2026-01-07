
manualInspectionUI <- function(
    id,
    showTrim     = TRUE,
    showUndoTrim = TRUE,
    showDiscard  = TRUE,
    showStand    = FALSE,
    showAnnotate = TRUE
){
  
  ns <- NS(id)
  
  fluidRow(
    h1("TE Aid plots for manual curation")
    , sidebarLayout(
      sidebarPanel = sidebarPanel(
        width = 4
        , h5("TE library under inspection")
        , verbatimTextOutput(ns("teLibReview"), placeholder = TRUE)
        , selectizeInput(ns("teSeq"), label = "Select sequence to inspect", choices = NULL)
        , fluidRow(
          column(3, numericInput(ns("leftTrim"), "Left trim", value = 0))
          , column(3, numericInput(ns("rightTrim"), "Right trim", value = 0))
          , column(6, selectizeInput(ns("teDecision"), label = "TE annotation", choices = teClassification$AppName))
        )
        , fluidRow(
          if (showTrim)
            column(2, actionButton(ns("teTrimDiscard"), label = "Undo trimming")),
            column(2, checkboxInput(ns("waitTrim"), label = "Wait for\ntrimming", value = TRUE)),
            column(2, actionButton(ns("teTrim"), "Trim seq")),
          if (showDiscard)
            column(2, actionButton(ns("teDiscard"), "Discard seq")),
          if (showStand)
            column(2, actionButton(ns("teStand"), "To standby")),
          if (showAnnotate)
            column(2, actionButton(ns("teAnnotate"), "Save seq"))
        )
        # , verbatimTextOutput("te80TrimError")
        
        # , tableOutput("te80Class")
        , h4("TE coding")
        , tableOutput(ns("teCoding"))
        , h4("TE structure")
        , tableOutput(ns("teStructure"))
        , tableOutput(ns("teStats"))
      ) #end sidebarPanel for MCHelper_test
      , mainPanel = mainPanel(
        width = 8
        # , tableOutput("te80CuratedClass")
        , fluidRow(
          column(6, plotOutput(ns("teConsDivergence")))
          , column(6, plotlyOutput(ns("teConsCoverage")))
        )
        , fluidRow(
          column(6, plotOutput(ns("teConsSelf")))
          , column(6, plotOutput(ns("teConsStructure")))
        )
      )# end of mainPanel for MCHelper
    )#end sidebarLayout for MCHelper
  )
}

# One idea to promote advance in the curation steps is that manualInspectionServer returns the value of getMchStatus when the library that is being inspected is empty (no sequences). Then, each module can promote an updateTabsetPanel or even return the value of getMchStatus and the global server promote the updateTabsetPanel

manualInspectionServer <- function(id, fileName, teStats, genome, fileNames) {
  
  moduleServer(id, function(input, output, session) {
    
    teLib <- reactiveVal(teReadLib(fileName()))
    
    moduleDirs <- reactiveValues(
      moudle = dirname(fileName())
      , MI = paste0(dirname(fileName()), "/MI_MCH")
    )
    
    ######-
    #### Outputs ----
    ######-
    
    output$teLibReview <- renderText({
      req(fileName())
      fileName()
    })
    
    updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
    
    observeEvent(input$teSeq, {
      # input$teSeq <- names(teLibs$teAutoCuratedTmp)[1] #for debugging
      req(input$teSeq != "")
      seqName <- input$teSeq %>% strsplit("#") %>% unlist() %>% head(1)
      teAnnotation <- input$teSeq %>% strsplit("#") %>% unlist() %>% tail(1)
      
      updateSelectInput(session, inputId = "teDecision"
                        , selected = teAnnotation)
      
      teSeq <- teLib()[input$teSeq] #sequence under inspection
      updateNumericInput(inputId = "leftTrim", value = 1, min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
      updateNumericInput(inputId = "rightTrim", value = Biostrings::width(teSeq), max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
      
      teBlastSelf <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      teBlastGenome <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      
      ######-
      ##### TE-Aid plots ----
      ######-
      output$teConsDivergence <- renderPlot({
        teConsDivergencePlot(teSeq, blastFiles = teBlastGenome, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
      })
      output$teConsCoverage <- renderPlotly({
        teConsCoveragePlot(seqName, blastFiles = teBlastGenome, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
      })
      output$teConsSelf <- renderPlot({
        teConsSelfPlot(teSeq, blastFiles = teBlastSelf, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
      })
      output$teConsStructure <- renderPlot({
        teConsStructurePlot(teSeq, blastFiles = teBlastSelf, leftTrim = input$leftTrim, rightTrim = input$rightTrim)
      })
      
      ######-
      #### MCH tables ----
      ######-
      
      teTable <- tryCatch({ #this tryCatch is to check for trimming
        list.files(pattern = "denovo", path = moduleDirs$MI, recursive = TRUE, full.names = TRUE) %>%
          grep(pattern = seqName, value = TRUE) %>%
          read.table(sep = "\t", header = TRUE)
      }
      , error = function(e) read.table(paste0(moduleDirs$MI,"/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
      )
      
      output$telClass <- renderTable({
        teClassOutput(teTable, seqName)$teInfo
      })
      output$teCoding <- renderTable({
        teClassOutput(teTable, seqName)$teCoding
      }, colnames = FALSE
      )
      output$teStructure <- renderTable({
        teClassOutput(teTable, seqName)$teStruc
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
    observeEvent(event_data("plotly_click"), {
      click <- event_data("plotly_click")
      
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
    
    #### Trim TE ------
    observeEvent(input$teTrim, {
      teTrim(trimDir = paste0(dirname(fileName()), "/MI_MCH/trimming")
             , seqId = input$teSeq, teLib = teLib(), leftTrim = input$leftTrim
             , rightTrim = input$rightTrim, teGenome = genome(),
             wait = input$waitTrim)
    })
    
    #### Undo trimming ----
    observeEvent(input$teTrimDiscard, {
      seqName <- input$teSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
      seqFa <- paste0(moduleDirs$MI, "/trimming/", seqName, ".fa*")
      updateSelectizeInput(inputId = "teSeq", selected = "__tmp__", choices = c("__tmp__", names(teLib())))
      cat("Undoing the trimming of the sequence: ", seqName)
      unlink(seqFa, recursive = TRUE, expand = TRUE)
      updateSelectizeInput(inputId = "teSeq", choices = c(names(teLib())))
    })
    
    #### Discard TE model --------
    observeEvent(input$teDiscard, {
      req(length(teLib()) != 0)
      teSeq <- teLib()[input$teSeq]
      cat("Writting discarded library----\n")
      discardedLib <- paste0(dirname(fileName()), "/MI_MCH/discarded_sequences.fa")
      Biostrings::writeXStringSet(teSeq, file = discardedLib, append = TRUE)
      #remove original seq from automatic annotated lib
      cat("Removing seq from temporal Lib")
      teLib(teLib()[names(teLib()) != input$teSeq])
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLib(), file = fileName())
      clickData$click1 <- NULL
      clickData$click2 <- NULL
      
      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
      
      # if(length(teLibs$teAutoCuratedTmp) == 0) {
      #   updateSelectizeInput(session, inputId = "te80InputLib"
      #                        , choices = list.files(pattern = "^complete_models.fa", recursive = TRUE, full.names = TRUE)
      #                        , server = TRUE)
      #   showModal(modalDialog(
      #     title = "You finished reviewing the automatic curated TE models!!",
      #     # div(textOutput(outputId = "teMessage"))
      #     paste0("There are no more sequences to analyze in selected library: "
      #            , fileNames$teAutoCuratedTmpLib
      #            , "\nPlease change your input library for Manual Inspection models"
      #     )
      #   ))
      #   #update to 808080 models tab
      #   updateTabsetPanel(session, inputId = "mchTabs", selected = "56")
      #   loadLibs(fileNames, teLibs)
      #   # file.remove(fileNames$teAutoCuratedTmpLib)
      # }
    })
    
    #### Reannotating TE ------
    observeEvent(input$teAnnotate, {#if no change annotation, new annotation == old annotation
      req(length(teLib()) != 0)
      # output$teTrimError <- NULL #to remove message of trimming
      seqName <- input$teSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
      teSeq <- teLib()[input$teSeq]
      newAnnotation <- paste(
        seqName
        , input$teDecision
        , sep = "#"
      )
      #re-naming in manual.v2
      names(teSeq) <- newAnnotation
      
      # Check if TE has been trimmed and use the same Trim if present
      tryCatch({
        teBlastGenome <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
        trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
          strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
          paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
          read.table(header = TRUE, sep = "\t")
        teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
        teSeq
      }, error = function(e) teSeq)
      
      if(getMchStatus(fileNames) %in% 3:4) {
        if(grepl(pattern = "_inc|_unconfirmed", x = names(teSeq))) {
          #it is an incomplete or unconfirmed model
          cat("Writting incomplete model curated library----\n")
          Biostrings::writeXStringSet(teSeq, file = fileNames$teIncompleteModelsLib, append = TRUE)
        }else{
          #it is a complete model
          cat("Writting complete model curated library----\n")
          Biostrings::writeXStringSet(teSeq, file = fileNames$teCompleteModelsLib, append = TRUE)
        }
      } else if(getMchStatus(fileNames) == 7) {
        # We are analyzing complete models
        cat("Writting a new family curated library----\n")
        Biostrings::writeXStringSet(teSeq, file = fileNames$te80RecovLib, append = TRUE)
      } else if(getMchStatus(fileNames) == 9) {
        # We are analyzing incomplete models
        cat("Writting a new family curated library----\n")
        Biostrings::writeXStringSet(teSeq, file = fileNames$teIncompleteRecovLib, append = TRUE)
      }
      
      
      #remove original seq from automatic annotated lib
      cat("Removing seq from temporal Lib")
      teLib(teLib()[names(teLib()) != input$teSeq])
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLib(), file = fileName())
      clickData$click1 <- NULL
      clickData$click2 <- NULL
      
      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
      
      # if(length(teLibs$teAutoCuratedTmp) == 0) {
      #   updateSelectizeInput(session, inputId = "te80InputLib"
      #                        , choices = list.files(pattern = "^complete_models.fa", recursive = TRUE, full.names = TRUE)
      #                        , server = TRUE)
      #   showModal(modalDialog(
      #     title = "You finished reviewing the automatic curated TE models!!",
      #     # div(textOutput(outputId = "teMessage"))
      #     paste0("There are no more sequences to analyze in selected library: "
      #            , fileNames$teAutoCuratedTmpLib
      #            , "\nPlease change your input library for Manual Inspection models"
      #     )
      #   ))
      #   #update to 808080 models tab
      #   updateTabsetPanel(session, inputId = "mchTabs", selected = "56")
      #   loadLibs(fileNames, teLibs)#trial to load libs automatically
      #   # file.remove(fileNames$teAutoCuratedTmpLib)
      # }
    })
    
    #### Standby TE model --------
    observeEvent(input$teStand, {
      req(length(teLib()) > 0)
      seqName <- input$teSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
      teSeq <- teLib()[input$teSeq]
      #     strain <- input$te80InputLib %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 5) %>% unlist()
      # input$te80Decision <- "CLASSI/Prueba" # debugging
      newAnnotation <- paste(
        seqName
        , input$teDecision
        , sep = "#"
      )
      names(teSeq) <- newAnnotation
      
      # Check if TE has been trimmed and use the same Trim if present
      tryCatch({
        teBlastGenome <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
        trimPos <- grep("trimming", teBlastGenome, value = TRUE) %>%
          strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
          paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
          read.table(header = TRUE, sep = "\t")
        teSeq <- subseq(teSeq, start = trimPos$leftTrim, end = trimPos$rightTrim)
        teSeq
      }, error = function(e) teSeq)
      
      # Send to standby lib
      cat("Writting to standby library----\n")
      Biostrings::writeXStringSet(teSeq, file = fileNames$teStandbyLib, append = TRUE)
      
      #remove original seq from automatic annotated lib
      cat("Removing seq from temporal Lib")
      teLib(teLib()[names(teLib()) != input$teSeq])
      
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLib(), file = fileName())
      
      clickData$click1 <- NULL
      clickData$click2 <- NULL
      
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
      # if(length(teLibs$teNon80TmpLib) == 0){
      #   showModal(modalDialog(
      #     title = "You finished reviewing the non 80-80-80 TE models!!",
      #     paste0("There are sequences to analyze in selected library: "
      #            , fileNames$teNon80TmpLib
      #            , "\nPlease change your input library for 80-80-80 models"
      #     )
      #   ))
      #   updateTabsetPanel(session, inputId = "mchTabs", selected = "7")
      #   loadLibs(fileNames, teLibs)
      # }
      # updateSelectizeInput(session, inputId = "te70InputLib"
      #                      , choices = list.files(pattern = "^standby_sequences.fa", recursive = TRUE, full.names = TRUE)
      #                      , server = TRUE)
    })
  })#end of moduleServer
}
