#' Show a log file in a modal dialog with auto-scroll
#'
#' Server-only Shiny module that displays the contents of a log file
#' inside a modal dialog (`showModal()`), with automatic scrolling
#' to the bottom. Intended for viewing running or completed process logs.
#'
#' The modal includes a "Close" button and supports large log files
#' via a scrollable `<pre>` container. Auto-scroll is implemented
#' using embedded JavaScript that scrolls to the bottom on render.
#'
#' @param id Character string. Module ID (required by Shiny modules,
#'   even though no UI elements are created).
#' @param log_path Character string. Path to the log file to display.
#' @param title Character string. Title of the modal dialog.
#'
#' @details
#' This is a server-only module: no corresponding UI function is needed.
#' The module can safely be called from multiple `observeEvent()` blocks.
#'
#' Auto-scroll behavior scrolls the log container to the bottom
#' when the modal is shown. If the file does not exist, a warning
#' message is displayed instead of the log contents.
#'
#' @return None. This function is called for its side effect
#'   (displaying a modal dialog).
#'
#' @examples
#' \dontrun{
#' observeEvent(input$show_log, {
#'   logModalServer("log1", "/path/to/process.log")
#' })
#' }

logModalServer <- function(id, log_path, title = "Log file", nLines = NULL) {
  moduleServer(id, function(input, output, session) {
    
    # Read log safely
    if (is.null(log_path) || !file.exists(log_path)) {
      log_text <- "Log file does not exist or path is invalid."
    } else {
      if(is.null(nLines)) {
        log_text <- paste(readLines(log_path, warn = FALSE), collapse = "\n")
      } else {
        log_text <- paste(tail(readLines(log_path, warn = FALSE), nLines), collapse = "\n")
      }
    }
    
    showModal(
      modalDialog(
        title = title,
        
        # Log container
        tags$pre(
          id = "log_container",
          log_text,
          style = "
            max-height: 70vh;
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
          HTML(
            "
            setTimeout(function() {
              var el = document.getElementById('log_container');
              if (el) {
                el.scrollTop = el.scrollHeight;
              }
            }, 50);
            "
          )
        ),
        
        footer = modalButton("Close"),
        size = "l",
        easyClose = TRUE
      )
    )
  })
}
