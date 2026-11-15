
#' Manual Inspection UI Module
#'
#' Renders the manual inspection panel used in every curation step. The panel
#' contains sequence selection controls, trim inputs, decision buttons, TE-Aid
#' plots, and an optional extended MSA viewer.
#'
#' @param id Character. Shiny module namespace ID.
#' @param showTrim Logical. Whether to show trim-position inputs and the "Trim
#'   seq" / "Undo trimming" buttons. Default is \code{TRUE}.
#' @param showUndoTrim Logical. Whether to show the "Undo trimming" button.
#'   Default is \code{TRUE}.
#' @param showDiscard Logical. Whether to show the "Discard seq" button.
#'   Default is \code{TRUE}.
#' @param showSave Logical. Whether to show the "Save seq" button.
#'   Default is \code{TRUE}.
#' @param showNext Logical. Whether to show the "Next seq" button.
#'   Default is \code{FALSE}.
#' @param showPrev Logical. Whether to show the "Previous seq" button.
#'   Default is \code{FALSE}.
#' @param showAnnotate Logical. Whether to show the "Re-classify" button.
#'   Default is \code{FALSE}.
#' @param showProgress Logical. Whether to show the inspection progress bar.
#'   Default is \code{TRUE}.
#'
#' @return A \code{tagList} of UI elements.
manualInspectionUI <- function(
    id,
    showTrim     = TRUE,
    showUndoTrim = TRUE,
    showDiscard  = TRUE,
    showSave = TRUE
    , showNext = FALSE
    , showPrev = FALSE
    , showAnnotate = FALSE
    , showProgress = TRUE
){
  
  ns <- NS(id)
  
  tagList(
    h1("Manual Inspection panel")
    , conditionalPanel(
      condition = "input.showMsaExt == true",
      ns = ns,
      shinyjs::hidden(
        tags$div(
          id = ns("msaExtSpinner"),
          style = "text-align: center; padding: 40px;",
          tags$i(class = "fa fa-spinner fa-spin", style = "font-size: 40px; color: #3c8dbc;"),
          tags$p("Loading extended MSA...")
        )
      ),
      column(12, plotlyOutput(ns("teMsaPlotExt"), height = "400px"))
    )
    , sidebarLayout(
      sidebarPanel = sidebarPanel(
        width = 5
        , h5("TE library under inspection")
        , verbatimTextOutput(ns("teLibReview"), placeholder = TRUE)
        , fluidRow(
          column(9, selectizeInput(ns("teSeq"), label = "Select sequence to inspect", choices = NULL))
          , br()
          , column(1, infoButtonUI(ns("miInfo"), label = "Instructions"))
          ) 
        , fluidRow(
          if (showTrim)
            column(3,
                   numericInput(
                     inputId = ns("trimLeft"),
                     label = "Trim left",
                     min = 1,
                     max = 10,
                     value = 1,
                     step = 1
                   )
            )
          , if (showTrim)
            column(3,
                   numericInput(
                     inputId = ns("trimRight"),
                     label = "Trim right",
                     min = 1,
                     max = 10,
                     value = 10,
                     step = 1
                   )
            )
          , br() #to visually lower the buttons at the same level as dropdown menus
          , if (showTrim) column(2, actionButton(ns("teTrim"), "Trim seq"))
          , if (showTrim)  column(2, checkboxInput(ns("waitTrim"), label = "Wait for\ntrimming", value = TRUE))
          , if (showTrim) column(2, actionButton(ns("teTrimDiscard"), label = "Undo trimming"))
        )
        , fluidRow(
          column(4
                 , selectizeInput(ns("teDecision")
                                  , label = "TE classification"
                                  , choices = teClassification$AppName
                 )
          )
          , br() #to visually lower the buttons at the same level as dropdown menus
          , if(showPrev) column(2, actionButton(ns("tePrev"), label = "Previous seq"))
          , if(showNext) column(2, actionButton(ns("teNext"), label = "Next seq"))
          , if (showSave) column(2, actionButton(ns("teSave"), "Save seq"))
          , if(showAnnotate) column(2, actionButton(ns("teAnnotate"), "Re-classify"))
          , if (showDiscard) column(2, actionButton(ns("teDiscard"), "Discard seq"))
          , column(2, checkboxInput(ns("showMsaExt"), "Show extended MSA", value = FALSE))
        )
        , fluidRow(
          column(5, tableOutput(ns("teCoding")))
          , column(4, offset = 3, tableOutput(ns("teStructure")))
        )
        # , tableOutput(ns("teStats"))
        , if (showProgress) h3("Manual Inspection progress")
        , if (showProgress) uiOutput(ns("teStatus"))
      ) #end sidebarPanel for MCHelper_test
      , mainPanel = mainPanel(
        width = 7
          , column(6, plotlyOutput(ns("teConsDivergence")))
          , column(6, plotlyOutput(ns("teConsCoverage")))
          , column(6, plotlyOutput(ns("teConsSelf")))
          , column(6, plotlyOutput(ns("teConsStructure")))
          # , column(12, plotlyOutput(ns("teMsaPlot"), height = "400px"))
      )# end of mainPanel for MCHelper
    )#end sidebarLayout for MCHelper
  )
}


#' Manual Inspection Server Module
#'
#' Drives the interactive manual-inspection workflow. Populates the sequence
#' selector from the library under review, renders TE-Aid plots (divergence,
#' coverage, self dotplot, consensus structure), handles trim, save, discard,
#' next/previous, and re-classify actions, and tracks inspector progress.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileName A \code{reactiveVal} returning the path to the temporary
#'   library FASTA currently under inspection.
#' @param teStats Reserved; currently unused. Pass \code{NULL}.
#' @param genome A reactive expression returning the path to the genome FASTA.
#' @param fileNames A \code{reactiveValues} (or plain list) containing all
#'   pipeline file paths as populated by \code{updateFileNames()}.
#' @param mchStatus Reactive value holding the current pipeline status code.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param md_path Optional character string. Path to a Markdown help file.
#'
#' @return None. Called for side-effects.
manualInspectionServer <- function(id, fileName, teStats, genome, fileNames, mchStatus, teLibs, md_path) {
  
  moduleServer(id, function(input, output, session) {
    
    teLib <- reactiveVal(teReadLib(fileName()))
    
    teIndex <- reactiveVal({
      tryCatch({
        last_idx <- read.table(paste0(dirname(fileName()), "/last_index.txt"))$V1
        min(last_idx, length(teLib())) #prevent empty seq when the last one is removed
      }, error = function(e) 1)
    }) #initialize index for final review
    
    moduleDirs <- reactiveValues(
      moudle = dirname(fileName())
      , MI = paste0(dirname(fileName()), "/MI_MCH")
    )
    
    ###-
    #### Outputs ----
    ###-
    
    output$teLibReview <- renderText({
      req(fileName())
      fileName()
    })
    
    observe({
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()), selected = names(teLib())[teIndex()])
    })
    
    markdownInfoServer(
      id = "miInfo",
      md_path = md_path,
      title = "Manual Inspection help"
    )
    
    output$teStatus <- renderUI({
      nonTmpLib <- gsub("tmp_", replacement = "", fixed = TRUE, fileName())
      lib <- teReadLib(nonTmpLib)
      if (is.null(lib) || length(lib) == 0) {
        # No sequences available; avoid calling addProgressBar2 with totalSeqs == 0
        return(HTML(""))
      }
      totalSeqs <- length(lib)
      inspected <- totalSeqs - length(teLib())
      HTML(addProgressBar2(inspected, totalSeqs))
    })
    
    observeEvent(input$teSeq, {
      # input$teSeq <- names(teLibs$teFinalNR)[1] #for debugging
      
      req(input$teSeq)
      # Reset extended MSA visibility when switching sequence
      updateCheckboxInput(session, "showMsaExt", value = FALSE)
      
      
      teIds <- names(teLib())
      teIdx <- which(input$teSeq == teIds)
      teIndex(teIdx)
      write.table(teIndex(), file = paste0(dirname(fileName()), "/last_index.txt"), row.names = FALSE, col.names = FALSE)

      seqData$seqName <- input$teSeq %>% strsplit("#") %>% unlist() %>% head(1)
      teAnnotation <- input$teSeq %>% strsplit("#") %>% unlist() %>% tail(1)
      
      updateSelectInput(session, inputId = "teDecision"
                        , selected = teAnnotation)
      
      seqData$teSeq <- teLib()[input$teSeq] #sequence under inspection
      trimRange$left <- 1
      trimRange$right <- Biostrings::width(seqData$teSeq)
      trimRange$seqWidth <- Biostrings::width(seqData$teSeq)
      
      updateNumericInput(
        inputId = "trimLeft"
        , value = trimRange$left
        , min = 1
        , max = Biostrings::width(seqData$teSeq)
      )
      updateNumericInput(
        inputId = "trimRight"
        , value = trimRange$right
        , min = 1
        , max = Biostrings::width(seqData$teSeq)
      )
      
      seqData$teBlastSelf <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqData$seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      seqData$teBlastGenome <- list.files(dirname(fileName()), pattern = glob2rx(paste0(seqData$seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
      
      
      ###-
      #### MCH tables ----
      ###-
      
      seqData$teTable <- tryCatch({ #this tryCatch is to check for trimming
        list.files(pattern = "denovo", path = moduleDirs$MI, recursive = TRUE, full.names = TRUE) %>%
          grep(pattern = seqData$seqName, value = TRUE) %>%
          read.table(sep = "\t", header = TRUE)
      }
      , error = function(e) read.table(paste0(moduleDirs$MI,"/denovoLibTEs_PC.classif"), sep = "\t", header = TRUE)
      )
    })
    
    ###-
    #### Capture for trimming sequences----
    ###-
    trimRange <- reactiveValues(
      left = NULL,
      right = NULL,
      seqWidth = NULL
    )
    
    # Reactive values for sequence-specific data
    seqData <- reactiveValues(
      teSeq = NULL,
      seqName = NULL,
      teBlastSelf = NULL,
      teBlastGenome = NULL,
      teTable = NULL
    )
    
    # Update trimValues with plotly relayout from the coverage plot (source = "A")
    observeEvent(event_data("plotly_relayout", source = "A"), {

      ed <- event_data("plotly_relayout", source = "A")
      if (is.null(ed)) return()
      
      # Require sequence width to be set
      req(trimRange$seqWidth)

      # zoom horizontal
      if (all(c("xaxis.range[0]", "xaxis.range[1]") %in% names(ed))) {
      #
        left  <- floor(ed[["xaxis.range[0]"]])
        right <- ceiling(ed[["xaxis.range[1]"]])
        
        # Clamp boundaries to valid sequence range
        left  <- max(1, left)
        right <- min(trimRange$seqWidth, right)

        trimRange$left  <- left
        trimRange$right <- right
      #
        updateNumericInput(
          session,
          "trimLeft",
          value = left
        )
        updateNumericInput(
          session,
          "trimRight",
          value = right
        )
      }
      
      
      # Handle double-click reset (autorange event)
      if ("xaxis.autorange" %in% names(ed) && ed[["xaxis.autorange"]] == TRUE) {
        # Reset to full sequence boundaries
        trimRange$left  <- 1
        trimRange$right <- trimRange$seqWidth
        
        updateNumericInput(
          session,
          "trimLeft",
          value = 1
        )
        updateNumericInput(
          session,
          "trimRight",
          value = trimRange$seqWidth
        )
      }
    })
    
    
    # Numeric inputs update the trim range
    observeEvent(input$trimLeft, {
      req(input$trimLeft)
      newLeft <- input$trimLeft
      trimRange$left <- newLeft
      # Ensure right boundary is not less than left; clamp if necessary
      if (!is.null(trimRange$right) && trimRange$right < newLeft) {
        trimRange$right <- newLeft
        updateNumericInput(
          session,
          "trimRight",
          value = newLeft,
          min   = newLeft
        )
      } else {
        updateNumericInput(
          session,
          "trimRight",
          min = newLeft
        )
      }
    })
    
    observeEvent(input$trimRight, {
      req(input$trimRight)
      newRight <- input$trimRight
      trimRange$right <- newRight
      # Ensure left boundary is not greater than right; clamp if necessary
      if (!is.null(trimRange$left) && trimRange$left > newRight) {
        trimRange$left <- newRight
        updateNumericInput(
          session,
          "trimLeft",
          value = newRight,
          max   = newRight
        )
      } else {
        updateNumericInput(
          session,
          "trimLeft",
          max = newRight
        )
      }
    })
    
    ###-
    #### TE-Aid plots ----
    ###-
    # These are outside observeEvent so they react to both sequence changes AND trim range changes
    output$teConsDivergence <- renderPlotly({
      req(seqData$teSeq, seqData$teBlastGenome, trimRange$left, trimRange$right)
      p1 <- teConsDivergencePlot(seqData$teSeq, blastFiles = seqData$teBlastGenome, leftTrim = trimRange$left, rightTrim = trimRange$right)
      # Convert to plotly with source="A" for trim region interaction
      p1_plotly <- plotly::ggplotly(p1, source = "A") %>%
        plotly::layout(
          dragmode = "zoom",
          yaxis = list(fixedrange = TRUE),  # Lock y-axis zoom
          legend = list(
            orientation = "h",
            x = 0.5,
            y = -0.2,
            xanchor = "center",
            yanchor = "top"
          )
          , title = list(
            text = paste0(
              "<b>", p1@labels$title, "</b><br><sup>", p1@labels$subtitle, "</sup>"
            ),
            font = list(color = "black"),
            x = 0.5,
            xanchor = "center"
          )
          , margin = list(
            t = 50
          )
        ) %>%
        plotly::style(
          hoverinfo = "none"
        ) %>%
        plotly::config(
          modeBarButtonsToRemove = list(
            "zoom"
            , "zoomIn", "zoomOut"
            , "pan", "autoScale"
            , "hoverClosestCartesian", "hoverCompareCartesian"
          )
          , displaylogo = FALSE
        )
      
      
      # Register relayout event for interactive zoom
      plotly::event_register(p1_plotly, "plotly_relayout")
      
      p1_plotly
    })
    
    output$teConsCoverage <- renderPlotly({
      req(seqData$seqName, seqData$teBlastGenome, trimRange$left, trimRange$right)
      # Get ggplot object from the plotting function
      covPlot <- teConsCoveragePlot(seqData$seqName, blastFiles = seqData$teBlastGenome, leftTrim = trimRange$left, rightTrim = trimRange$right)
      
      # Convert to plotly with proper source parameter and layout
      p <- plotly::ggplotly(covPlot, source = "A") %>%
        layout(
          dragmode = "zoom",
          yaxis = list(fixedrange = TRUE),
          legend = list(
            orientation = "h",    # Horizontal
            x = 0.5,              # Centered horizontally
            y = -0.2,             # Below the plot
            xanchor = "center",   # Anchored to center
            yanchor = "top"       # Anchored to top
          )
        ) %>%
        plotly::config(
          modeBarButtonsToRemove = list(
            "zoom"
            , "zoomIn", "zoomOut"
            , "pan", "autoScale"
            , "hoverClosestCartesian", "hoverCompareCartesian"
          )
          , displaylogo = FALSE
        )
      # Register the relayout event for this plot
      event_register(p, "plotly_relayout")
      p
    })
    
    output$teConsSelf <- renderPlotly({
      req(seqData$teSeq, seqData$teBlastSelf, trimRange$left, trimRange$right)
      p <- teConsSelfPlot(seqData$teSeq, blastFiles = seqData$teBlastSelf, leftTrim = trimRange$left, rightTrim = trimRange$right)
      # Convert to plotly with source="A" for trim region interaction
      p_plotly <- plotly::ggplotly(p, source = "A") %>%
        plotly::layout(
          dragmode = "zoom",
          yaxis = list(fixedrange = TRUE)  # Lock y-axis zoom
          , showlegend = FALSE
        ) %>%
        plotly::style(
          hoverinfo = "none"
        ) %>%
        plotly::config(
          modeBarButtonsToRemove = list(
            "zoom"
            , "zoomIn", "zoomOut"
            , "pan", "autoScale"
            , "hoverClosestCartesian", "hoverCompareCartesian"
          )
          , displaylogo = FALSE
        )
      
      # Register relayout event for interactive zoom
      plotly::event_register(p_plotly, "plotly_relayout")
      
      p_plotly
    })
    
    output$teConsStructure <- renderPlotly({
      req(seqData$teSeq, seqData$teBlastSelf, trimRange$left, trimRange$right)
      # p <- teConsStructurePlot(seqData$teSeq, blastFiles = seqData$teBlastSelf, leftTrim = trimRange$left, rightTrim = trimRange$right)
      # # Convert to plotly with source="A" for trim region interaction
      # p_plotly <- plotly::ggplotly(p, source = "A") %>%
      #   plotly::layout(
      #     dragmode = "zoom",
      #     yaxis = list(fixedrange = TRUE)  # Lock y-axis zoom
      #     , annotations = list(
      #       ax = p@layers$geom_segment$data$xend[1]
      #       , y = p@layers$geom_segment$data$y
      #       , x = p@layers$geom_segment$data$xend
      #       , showarrow = TRUE
      #     )
      #   )
      # 
      # # Register relayout event for interactive zoom
      # plotly::event_register(p_plotly, "plotly_relayout")
      # 
      # p_plotly
      teConsStructurePlotly(seqData$teSeq, blastFiles = seqData$teBlastSelf, leftTrim = trimRange$left, rightTrim = trimRange$right) %>%
        plotly::config(
          modeBarButtonsToRemove = list(
            "zoom"
            , "zoomIn", "zoomOut"
            , "pan", "autoScale"
            , "hoverClosestCartesian", "hoverCompareCartesian"
          )
          , displaylogo = FALSE
        ) %>%
        add_MCH_ORF(p = ., MCH_structural_table = seqData$teTable, seqName = seqData$seqName)
    })
    
    # Reactive expression to resolve MSA file path (only depends on sequence, not trim range)
    # This prevents re-discovering the file on every trim slider change
    msaFilePath <- reactive({
      req(input$teSeq)
      req(seqData$seqName, moduleDirs$MI)

      # First, search recursively for MSA files (to find both trimmed and original versions)
      # This is similar to how blast files are searched (line 159)
      msa_file <- list.files(
        path = dirname(fileName()),
        pattern = glob2rx(paste0("*", seqData$seqName, "*")),
        recursive = TRUE,
        full.names = TRUE
      ) %>%
        grep(pattern = "MI_MCH", value = TRUE) %>%
        grep(pattern = "\\.mafft$", value = TRUE)

      # Prioritize trimmed MSA files over original ones
      # Trimmed files are in trimming/<seqName>.fa_MCH/MSA_seeds/
      trimmed_msa <- grep("trimming", msa_file, value = TRUE)

      if (length(trimmed_msa) > 0) {
        # Use trimmed MSA file (use first match if multiple exist)
        selected_msa <- trimmed_msa[1]
        if (length(trimmed_msa) > 1) {
          warning(paste("Multiple trimmed MSA files found for", seqData$seqName,
                       "- using:", basename(selected_msa)))
        }
        list(
          path = selected_msa,
          suppressWarning = FALSE
        )
      } else if (length(msa_file) > 0) {
        # Use original MSA file
        selected_msa <- msa_file[1]
        if (length(msa_file) > 1) {
          warning(paste("Multiple MSA files found for", seqData$seqName,
                       "- using:", basename(selected_msa)))
        }
        list(
          path = selected_msa,
          suppressWarning = FALSE
        )
      } else {
        # No MSA file found - teMsaPlot will handle this with informative message
        list(
          path = paste0(moduleDirs$MI, "/MSA_seeds/", seqData$seqName, ".mafft"),
          suppressWarning = TRUE
        )
      }
    })

    # Load and cache MSA data per sequence (reactive to seqData$seqName only)
    # This prevents re-reading/reshaping the MSA file on every trim slider change
    msaDataReactive <- reactive({
      msa_info <- msaFilePath()

      if (msa_info$suppressWarning) {
        suppressWarnings(
          loadMsaData(msa_info$path)
        )
      } else {
        loadMsaData(msa_info$path)
      }
    })

    output$teMsaPlot <- renderPlotly({
      # Get cached MSA data (recomputed only when the sequence changes)
      # MSA plot is independent of trim range - shows full alignment
      msa_data <- msaDataReactive()

      # Use native plotly implementation for better performance
      # teMsaPlotly handles error plots internally
      # Pass NULL for trim lines since MSA shows full alignment independent of trim
      p <- teMsaPlotly(
        msa_data = msa_data,
        leftTrim = NULL,
        rightTrim = NULL
      ) 
      event_register(p, "plotly_relayout")
      p
    })
    
    observeEvent(event_data("plotly_relayout", source = "teMSA"), {
      ed <- event_data("plotly_relayout", source = "teMSA")
      if (is.null(ed)) {
        return()
      }
      
      # Handle double-click reset (autorange event) - unpopulate text
      if ("xaxis.autorange" %in% names(ed) && ed[["xaxis.autorange"]] == TRUE) {
        # Clear text trace data when zooming out to full view
        plotlyProxy(
          outputId = "teMsaPlot",
          session = session
        ) %>%
          plotlyProxyInvoke(
            "restyle",
            list(
              x = list(numeric(0)),
              y = list(character(0)),
              text = list(character(0)),
              visible = FALSE
            ),
            list(1)
          )
        return()
      }
      
      # Handle horizontal zoom events
      if (all(c("xaxis.range[0]", "xaxis.range[1]") %in% names(ed))) {
        left  <- floor(ed[["xaxis.range[0]"]])
        right <- ceiling(ed[["xaxis.range[1]"]])
        zoom_width <- right - left
        
        # Get MSA data to extract visible bases
        msa_data <- msaDataReactive()
        
        # Only show text when zoomed to less than 100 columns
        if (abs(zoom_width) < 100 && !is.null(msa_data$data)) {
          # Extract only the visible range of positions
          df <- msa_data$data
          
          # Clamp to valid position range
          left <- max(1, left)
          right <- min(msa_data$n_pos, right)
          
          # Filter data to only visible positions
          df_visible <- df[df$pos >= left & df$pos <= right, ]
          
          # Replace gaps with empty strings for cleaner display
          df_visible$base[df_visible$base == "-"] <- ""
          
          # Prepare data for text trace (only visible positions)
          text_x <- df_visible$pos
          text_y <- df_visible$seq
          text_labels <- df_visible$base
          
          # Prepare custom hover text with only position and copy name
          hover_text <- paste0(
            "Copy: ", df_visible$seq, "<br>",
            "Position: ", df_visible$pos
          )
          
          # Update text trace with only visible data
          plotlyProxy(
            outputId = "teMsaPlot",
            session = session
          ) %>%
            plotlyProxyInvoke(
              "restyle",
              list(
                x = list(text_x),
                y = list(text_y),
                text = list(text_labels),
                hovertext = list(hover_text),
                hoverinfo = list("text"),
                visible = TRUE
              ),
              list(1)  # Index 1 is the text trace
            )
        } else {
          # Hide text when zoomed out or no data
          plotlyProxy(
            outputId = "teMsaPlot",
            session = session
          ) %>%
            plotlyProxyInvoke(
              "restyle",
              list(
                x = list(numeric(0)),
                y = list(character(0)),
                text = list(character(0)),
                visible = FALSE
              ),
              list(1)
            )
        }
      }
    })
    
    #### Extended MSA ----
    
    # Reactive expression to resolve MSA file path (only depends on sequence, not trim range)
    # This prevents re-discovering the file on every trim slider change
    msaFilePathExt <- reactive({
      req(input$teSeq)
      req(seqData$seqName, moduleDirs$MI)
      
      # First, search recursively for MSA files (to find both trimmed and original versions)
      # This is similar to how blast files are searched (line 159)
      msa_file <- list.files(
        path = dirname(fileName()),
        pattern = glob2rx(paste0("*", seqData$seqName, "*")),
        recursive = TRUE,
        full.names = TRUE
      ) %>%
        grep(pattern = "MI_MCH", value = TRUE) %>%
        grep(pattern = "MSA_extended", value = TRUE) %>%
        grep(pattern = "\\.aln.fa$", value = TRUE)
      
      # Prioritize trimmed MSA files over original ones
      # Trimmed files are in trimming/<seqName>.fa_MCH/MSA_seeds/
      trimmed_msa <- grep("trimming", msa_file, value = TRUE)
      
      if (length(trimmed_msa) > 0) {
        # Use trimmed MSA file (use first match if multiple exist)
        selected_msa <- trimmed_msa[1]
        if (length(trimmed_msa) > 1) {
          warning(paste("Multiple trimmed MSA files found for", seqData$seqName,
                        "- using:", basename(selected_msa)))
        }
        list(
          path = selected_msa,
          suppressWarning = FALSE
        )
      } else if (length(msa_file) > 0) {
        # Use original MSA file
        selected_msa <- msa_file[1]
        if (length(msa_file) > 1) {
          warning(paste("Multiple MSA files found for", seqData$seqName,
                        "- using:", basename(selected_msa)))
        }
        list(
          path = selected_msa,
          suppressWarning = FALSE
        )
      } else {
        # No MSA file found - teMsaPlot will handle this with informative message
        list(
          path = paste0(moduleDirs$MI, "/MSA_extended/", seqData$seqName, ".aln.fa"),
          suppressWarning = TRUE
        )
      }
    })
    
    # Load and cache MSA data per sequence (reactive to seqData$seqName only)
    # This prevents re-reading/reshaping the MSA file on every trim slider change
    msaDataReactiveExt <- reactive({
      msa_info <- msaFilePathExt()
      
      if (msa_info$suppressWarning) {
        suppressWarnings(
          loadMsaData(msa_info$path, max_seqs = 10)
        )
      } else {
        loadMsaData(msa_info$path, max_seqs = 10)
      }
    })
    
    # Show spinner when user enables extended MSA, hide when rendering is done
    observeEvent(input$showMsaExt, {
      shinyjs::toggle("msaExtSpinner", condition = isTRUE(input$showMsaExt))
    })
    
    output$teMsaPlotExt <- renderPlotly({
      # Only render when the extended MSA checkbox is checked
      req(input$showMsaExt)
      # Get cached MSA data (recomputed only when the sequence changes)
      # MSA plot is independent of trim range - shows full alignment
      msa_data <- msaDataReactiveExt()
      
      # Use native plotly implementation for better performance
      # teMsaPlotly handles error plots internally
      # Pass NULL for trim lines since MSA shows full alignment independent of trim
      p <- teMsaPlotly(
        msa_data = msa_data,
        leftTrim = NULL,
        rightTrim = NULL
        , source = "teMsaExt"
      ) 
      event_register(p, "plotly_relayout")
      shinyjs::hide("msaExtSpinner")
      p
    })
    
    
    observeEvent(event_data("plotly_relayout", source = "teMsaExt"), {
      ed <- event_data("plotly_relayout", source = "teMsaExt")
      if (is.null(ed)) {
        return()
      }
      
      # Handle double-click reset (autorange event) - unpopulate text
      if ("xaxis.autorange" %in% names(ed) && ed[["xaxis.autorange"]] == TRUE) {
        # Clear text trace data when zooming out to full view
        plotlyProxy(
          outputId = "teMsaPlotExt",
          session = session
        ) %>%
          plotlyProxyInvoke(
            "restyle",
            list(
              x = list(numeric(0)),
              y = list(character(0)),
              text = list(character(0)),
              visible = FALSE
            ),
            list(1)
          )
        return()
      }
      
      # Handle horizontal zoom events
      if (all(c("xaxis.range[0]", "xaxis.range[1]") %in% names(ed))) {
        left  <- floor(ed[["xaxis.range[0]"]])
        right <- ceiling(ed[["xaxis.range[1]"]])
        zoom_width <- right - left
        
        # Get MSA data to extract visible bases
        msa_data <- msaDataReactiveExt()
        
        # Only show text when zoomed to less than 100 columns
        if (abs(zoom_width) < 100 && !is.null(msa_data$data)) {
          # Extract only the visible range of positions
          df <- msa_data$data
          
          # Clamp to valid position range
          left <- max(1, left)
          right <- min(msa_data$n_pos, right)
          
          # Filter data to only visible positions
          df_visible <- df[df$pos >= left & df$pos <= right, ]
          
          # Replace gaps with empty strings for cleaner display
          df_visible$base[df_visible$base == "-"] <- ""
          
          # Prepare data for text trace (only visible positions)
          text_x <- df_visible$pos
          text_y <- df_visible$seq
          text_labels <- df_visible$base
          
          # Prepare custom hover text with only position and copy name
          hover_text <- paste0(
            "Copy: ", df_visible$seq, "<br>",
            "Position: ", df_visible$pos
          )
          
          # Update text trace with only visible data
          plotlyProxy(
            outputId = "teMsaPlotExt",
            session = session
          ) %>%
            plotlyProxyInvoke(
              "restyle",
              list(
                x = list(text_x),
                y = list(text_y),
                text = list(text_labels),
                hovertext = list(hover_text),
                hoverinfo = list("text"),
                visible = TRUE
              ),
              list(1)  # Index 1 is the text trace
            )
        } else {
          # Hide text when zoomed out or no data
          plotlyProxy(
            outputId = "teMsaPlotExt",
            session = session
          ) %>%
            plotlyProxyInvoke(
              "restyle",
              list(
                x = list(numeric(0)),
                y = list(character(0)),
                text = list(character(0)),
                visible = FALSE
              ),
              list(1)
            )
        }
      }
    })
    
    ###-
    #### MCH tables ----
    ###-
    output$telClass <- renderTable({
      req(seqData$teTable, seqData$seqName)
      teClassOutput(seqData$teTable, seqData$seqName)$teInfo
    })
    
    output$teCoding <- renderTable({
      req(seqData$teTable, seqData$seqName)
      teClassOutput(seqData$teTable, seqData$seqName)$teCoding
    }
    , colnames = TRUE
    , bordered = TRUE
    , caption = "TE coding table", caption.placement = "top"
    )
    
    output$teStructure <- renderTable({
      req(seqData$teTable, seqData$seqName)
      teClassOutput(seqData$teTable, seqData$seqName)$teStruc
    }
    , colnames = FALSE
    , caption = "TE Structure table", caption.placement = "top"
    )
    
    
    #### Trim TE ------
    observeEvent(input$teTrim, {
      # Store current sequence before trimming
      currentSeq <- input$teSeq
      # Call trim function and update the library with returned value
      updatedLib <- teTrimModule(
        inputId = "teSeq",
        seqId = currentSeq,
        trimDir = paste0(dirname(fileName()), "/MI_MCH/trimming"),
        teLib = teLib(),
        leftTrim = trimRange$left,
        rightTrim = trimRange$right,
        teGenome = genome(),
        wait = input$waitTrim,
        session = session
      )
      # Update the reactive library with the potentially reordered library
      teLib(updatedLib)
    })
    
    #### Undo trimming ----
    observeEvent(input$teTrimDiscard, {
      # Store current sequence to preserve selection
      currentSeq <- input$teSeq
      seqName <- currentSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
      seqFa <- paste0(moduleDirs$MI, "/trimming/", seqName, ".fa*")
      cat("Undoing the trimming of the sequence: ", seqName, "\n")
      unlink(seqFa, recursive = TRUE, expand = TRUE)
      # Force plot refresh by temporarily changing selection, then changing back
      # This triggers the observeEvent(input$teSeq) to reload the original TE-Aid plots
      allNames <- names(teLib())
      if(length(allNames) > 1) {
        # Find a temporary selection that's different from current
        tempSelection <- allNames[allNames != currentSeq][1]
        updateSelectizeInput(session = session, inputId = "teSeq", choices = allNames, selected = tempSelection)
        # Then immediately update back to the original selection
        # Shiny processes these sequentially, so both updates will fire
        updateSelectizeInput(session = session, inputId = "teSeq", choices = allNames, selected = currentSeq)
      } else {
        # Only one sequence - update twice with same selection to force reactive
        updateSelectizeInput(session = session, inputId = "teSeq", choices = allNames, selected = NULL)
        updateSelectizeInput(session = session, inputId = "teSeq", choices = allNames, selected = currentSeq)
      }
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
      
      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
      loadLibs(fileNames, teLibs)
    })
    
    #### Saving TE ------
    observeEvent(input$teSave, {#if no change annotation, new annotation == old annotation
      req(length(teLib()) != 0)
      # output$teTrimError <- NULL #to remove message of trimming
      seqName <- input$teSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
      teSeq <- teLib()[input$teSeq]
      if(input$teDecision == "") {
        showModal(modalDialog(
          title = "TE classification can't be empty"
          , footer = modalButton(label = "Close")
        ))
      }
      req(input$teDecision != "")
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
      
      if(getMchStatus(fileNames) == 4) {
        # We are curating complete models
        Biostrings::writeXStringSet(teSeq, file = fileNames$teCompleteKeptLib, append = TRUE)
      } else if(getMchStatus(fileNames) == 5) {
        # We are curating Complete kept non808080 models
        cat("Writting a new family from complete models----\n")
        Biostrings::writeXStringSet(teSeq, file = fileNames$teCompleteNon80RecovLib, append = TRUE)
      } else if(getMchStatus(fileNames) == 6) {
        # We are curating Incomplete non808080 models
        cat("Writting a new family from Incomplete models ----\n")
        Biostrings::writeXStringSet(teSeq, file = fileNames$teIncompleteNon80RecovLib, append = TRUE)
      }
      
      
      #remove original seq from automatic annotated lib
      cat("Removing seq from temporal Lib")
      teLib(teLib()[names(teLib()) != input$teSeq])
      cat("Writting temporary analyzed library----\n")
      Biostrings::writeXStringSet(teLib(), file = fileName())
      
      #update the TE seq to analyze
      updateSelectizeInput(session, inputId = "teSeq", choices = names(teLib()))
      loadLibs(fileNames, teLibs)
    })
    
    
    ###-
    #### Buttons for final review ----
    ###-
    
    ## "Next" button
    observeEvent(input$teNext, {
      new_idx <- teIndex() + 1
      if (new_idx >= 1 & new_idx <= length(teLib())) {
        teIndex(new_idx)
      }
      write.table(teIndex(), file = paste0(dirname(fileName()), "/last_index.txt"), row.names = FALSE, col.names = FALSE)
    })
    
    # "Previous" button
    observeEvent(input$tePrev, {
      new_idx <- teIndex() - 1
      if (new_idx >= 1) {
        teIndex(new_idx)
      }
      write.table(teIndex(), file = paste0(dirname(fileName()), "/last_index.txt"), row.names = FALSE, col.names = FALSE)
    })
    
    observeEvent(input$teAnnotate, {
      lib <- teLib()
      teIds <- names(lib)
      teIdx <- which(input$teSeq == teIds)
      print(teIdx)
      seqName <- input$teSeq %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
      newAnnotation <- paste(
        seqName
        , input$teDecision
        , sep = "#"
      )
      teIds[teIdx] <- newAnnotation
      names(lib) <- teIds
      teLib(lib) #update reactive object
      Biostrings::writeXStringSet(teLib(), filepath = fileName())
      updateSelectizeInput(session, inputId = "teSeq", selected = newAnnotation, choices = names(teLib()))
    })
    
    ###-
    #### Update curation step ----
    ###-
    observe({
      if(length(teLib()) == 0) {
        mchStatus(getMchStatus(fileNames))
      }
    })
  })#end of moduleServer
}
