#' Show a log file in a floating panel (dev mode) or a non-blocking spinner overlay (non-dev mode)
#'
#' Server-only Shiny module that monitors a running pipeline step.
#'
#' When \code{dev_mode} is \code{TRUE} (global variable set in
#' \code{TEamo_app.R}), a floating \code{absolutePanel} is inserted into
#' the page showing the live log content. The panel auto-scrolls and
#' auto-closes when \code{finished_token} is detected.
#'
#' When \code{dev_mode} is \code{FALSE}, a small non-blocking spinner panel is
#' inserted into the page via \code{insertUI}. The spinner title is the
#' \code{title} argument (i.e. the step currently being executed). Because it
#' uses \code{insertUI}/\code{removeUI} rather than a modal dialog, the
#' underlying UI remains fully interactive while the spinner is visible. The
#' spinner is removed automatically when \code{finished_token} is detected in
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
#' @param trigger A \code{reactiveVal} that is set to \code{TRUE} when the
#'   finished token is detected. Allows upstream observers to react to step
#'   completion.
#'
#' @return A list with element \code{finished}: a \code{reactiveVal} that
#'   becomes \code{TRUE} when the step completes.
#'
logPanelServer <- function(id, log_path,
                           title = "Log file",
                           nLines = NULL,
                           refresh_ms = 500,
                           finished_token = "MCHelper with TE-Aid successfully run"
                           , trigger = function(...) NULL) {
  
  moduleServer(id, function(input, output, session) {
    
    ns <- session$ns
    
    panel_id  <- ns("log_panel")
    spinner_id <- ns("spinner_panel")
    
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
      #### Non-dev mode: non-blocking spinner overlay ----
      ######-
      
      # Insert a small floating spinner panel via insertUI so the underlying
      # UI remains interactive. Removed automatically once finished_token is
      # detected; tracked by spinner_id so removal does not affect other modals.
      observeEvent(TRUE, {
        insertUI(
          selector = "body",
          where = "beforeEnd",
          ui = tags$div(
            id = spinner_id,
            role = "status",
            `aria-live` = "polite",
            `aria-label` = title,
            style = paste(
              "position: fixed; bottom: 20px; right: 20px;",
              "z-index: 1050; background: white;",
              "border: 1px solid #ddd; border-radius: 4px;",
              "padding: 12px 16px; box-shadow: 0 2px 8px rgba(0,0,0,0.2);",
              "display: flex; align-items: center; gap: 12px; min-width: 220px;"
            ),
            icon("spinner", class = "fa-spin", style = "font-size: 24px; flex-shrink: 0;"),
            tags$div(
              tags$strong(title),
              tags$p("Please wait...", style = "margin: 2px 0 0 0; font-size: 12px; color: #666;")
            )
          )
        )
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
        trigger(TRUE)
        if (dev_mode) {
          shinyjs::delay(5000, {# time to read the log and then auto-close
            removeUI(selector = paste0("#", panel_id))
          })
        } else {
          removeUI(selector = paste0("#", spinner_id))
        }
        showNotification(paste(title, "Process finished"), type = "message")
      }
    })
    return(list(finished = finished_once))
  })
}
