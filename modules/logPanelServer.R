#' Show a log file in a floating panel (dev mode) or a modal spinner (non-dev mode)
#'
#' Server-only Shiny module that monitors a running pipeline step.
#'
#' When \code{dev_mode} is \code{TRUE} (global variable set in
#' \code{TEammo_app.R}), a floating \code{absolutePanel} is inserted into
#' the page showing the live log content. The panel auto-scrolls and
#' auto-closes when \code{finished_token} is detected.
#'
#' When \code{dev_mode} is \code{FALSE}, a non-blocking \code{modalSpinner}
#' is shown instead. The spinner title is the \code{title} argument (i.e. the
#' step currently being executed). Users can dismiss the spinner manually; it
#' is also removed automatically when \code{finished_token} is detected in
#' the log file.
#'
#' In both modes, the module polls the log file and returns a reactive
#' \code{finished} flag that becomes \code{TRUE} once the step completes.
#'
#' @param id Character string. Module ID.
#' @param log_path Character string. Path to the log file.
#' @param title Character string. Panel/spinner title (step name).
#' @param nLines Integer. Number of log lines to display from the end
#'   (dev mode only).
#' @param refresh_ms Integer. Refresh interval in milliseconds.
#' @param finished_token Character string. Token that triggers auto-close.
#'
#' @return A list with element \code{finished}: a \code{reactiveVal} that
#'   becomes \code{TRUE} when the step completes.
#'
logPanelServer <- function(id, log_path,
                           title = "Log file",
                           nLines = NULL,
                           refresh_ms = 500,
                           finished_token = "MCHelper with TE-Aid successfully run") {
  
  moduleServer(id, function(input, output, session) {
    
    ns <- session$ns
    
    panel_id <- ns("log_panel")
    
    # --- Reactive log reader ---
    log_lines <- reactive({
      
      invalidateLater(refresh_ms, session)
      
      if (is.null(log_path) || !file.exists(log_path)) {
        return(character())
      }
      
      lines <- readLines(log_path, warn = FALSE)
      
      if (!is.null(nLines)) {
        lines <- tail(lines, nLines)
      }
      
      lines
    })
    
    if (dev_mode) {
      
      ######-
      #### Dev mode: floating log panel ----
      ######-
      
      # --- Render log text ---
      output$log_content <- renderText({
        paste(log_lines(), collapse = "\n")
      })
      
      # --- Insert floating panel ONCE ---
      observeEvent(TRUE, {
        
        insertUI(
          selector = "body",
          where = "beforeEnd",
          ui = absolutePanel(
            id = panel_id,
            class = "panel panel-default",
            fixed = TRUE,
            draggable = TRUE,
            top = 80,
            right = 20,
            width = 520,
            style = "z-index: 1050;",
            
            tags$div(
              style = "display:flex; justify-content: space-between; align-items:center;",
              tags$strong(title),
              actionButton(ns("close_panel"), "✖", class = "btn btn-link btn-sm")
            ),
            
            tags$pre(
              id = ns("log_container"),
              textOutput(ns("log_content")),
              style = "
                max-height: 60vh;
                overflow-y: auto;
                background-color: #f8f8f8;
                padding: 10px;
                border: 1px solid #ddd;
                font-size: 12px;
                white-space: pre-wrap;
              "
            ),
            
            # Auto-scroll JS
            tags$script(
              HTML(sprintf("
                setInterval(function() {
                  var el = document.getElementById('%s');
                  if (el) {
                    el.scrollTop = el.scrollHeight;
                  }
                }, 200);
              ", ns("log_container")))
            )
          )
        )
        
      }, once = TRUE)
      
      # --- Manual close ---
      observeEvent(input$close_panel, {
        removeUI(selector = paste0("#", panel_id))
      })
      
    } else {
      
      ######-
      #### Non-dev mode: modal spinner ----
      ######-
      
      # Show a non-blocking spinner whose title is the current pipeline step.
      # Users can dismiss it manually; it is also removed automatically when
      # finished_token is detected in the log file.
      observeEvent(TRUE, {
        modalSpinner(title = title, text = "Please wait...", close = TRUE)
      }, once = TRUE)
      
    }
    
    # --- Auto-close when finished (ONCE) ---
    finished_once <- reactiveVal(FALSE)
    observe({
      
      req(!finished_once())  
      
      lines <- log_lines()
      req(length(lines) > 0)
      
      last_line <- tail(lines, 5)
      
      if (any(grepl(pattern = finished_token, x = last_line))) {
        finished_once(TRUE)
        if (dev_mode) {
          shinyjs::delay(5000, {# time to read the log and then auto-close
            removeUI(selector = paste0("#", panel_id))
          })
        } else {
          removeModal()
        }
        showNotification(paste(title, "Process finished"), type = "message")
      }
    })
    return(list(finished = finished_once))
  })
}
