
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
            column(2, checkboxInput(ns("waitTrim"), label = "Wait for\ntrimming", value = TRUE)),
            column(2, actionButton(ns("teTrim"), "Trim seq")),
          if (showDiscard)
            column(3, actionButton(ns("teDiscard"), "Discard seq")),
          if (showStand)
            column(3, actionButton(ns("teStand"), "707070 seq")),
          if (showAnnotate)
            column(3, actionButton(ns("teAnnotate"), "Save seq"))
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

manualInspectionServer <- function(id, fileName, teLib, teStats, genome) {
  
  moduleServer(id, function(input, output, session) {
    
    ## ---- Mostrar fichero actual ----
    output$teLibReview <- renderText({
      req(fileName())
      fileName()
    })
    updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
    
    observeEvent(input$teSeq, {
      # input$teSeq <- names(teLibs$teAutoCuratedTmp)[1] #for debugging
      req(input$teSeq)
      seqName <- input$teSeq %>% strsplit("#") %>% unlist() %>% head(1)
      teAnnotation <- input$teSeq %>% strsplit("#") %>% unlist() %>% tail(1)
      
      updateSelectInput(session, inputId = "teDecision"
                        , selected = teAnnotation)
      
      teSeq <- teLib()[input$teSeq] #sequence under inspection
      updateNumericInput(inputId = "leftTrim", value = 1, min = 1, max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
      updateNumericInput(inputId = "rightTrim", value = Biostrings::width(teSeq), max = Biostrings::width(teSeq)) # right trim cannot be higher than the length of the sequence
      
      teBlastSelf <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      teBlastGenome <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      
      ## ---- Plots ----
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
      teTrim(trimDir = paste0(dirname(fileName()), "/1_MI_MCH/trimming")
             , seqId = input$teSeq, teLib = teLib(), leftTrim = input$leftTrim
             , rightTrim = input$rightTrim, teGenome = genome(),
             wait = input$waitTrim)
    })
      
      
      # teTable <- read.table(paste0(fileNames$te80OutDir,"/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
      


    # output$teStats <- renderTable({
    #   teCurationStats(
    #     teLibList = teStats
    #   )
    # }, rownames = TRUE)
    
    
    # output$teConsCoverage <- renderPlotly({
    #   req(teData())
    #   plot_te_coverage(teData())
    # })
    # 
    # output$teConsSelf <- renderPlot({
    #   req(teData())
    #   plot_te_self_similarity(teData())
    # })
    # 
    # output$teConsStructure <- renderPlot({
    #   req(teData())
    #   plot_te_structure(teData())
    # })
    
    ## ---- Tablas ----
    # output$teCoding <- renderTable({
    #   req(teData())
    #   te_coding_stats(teData())
    # })
    # 
    # output$teStructure <- renderTable({
    #   req(teData())
    #   te_structure_stats(teData())
    # })
    # 
    # output$teStats <- renderTable({
    #   req(teData())
    #   te_global_stats(teData())
    # })
    
    # ## ---- Acciones ----
    # observeEvent(input$teTrim, {
    #   req(fileName())
    #   trim_te_sequence(
    #     fileName(),
    #     left  = input$leftTrim,
    #     right = input$rightTrim
    #   )
    # })
    # 
    # observeEvent(input$teDiscard, {
    #   req(fileName())
    #   discard_te_sequence(fileName())
    # })
    # 
    # observeEvent(input$teStand, {
    #   req(fileName())
    #   standardize_te_sequence(fileName())
    # })
    # 
    # observeEvent(input$teAnnotate, {
    #   req(fileName())
    #   annotate_te_sequence(
    #     fileName(),
    #     decision = input$teDecision
    #   )
    # })
  })
}
