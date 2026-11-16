#' Add action buttons to each row of the master table
#'
#' Appends an \code{Action} column to the master table data frame containing
#' HTML-rendered Shiny action buttons. A "play" button is always added.
#' When the app is running in developer mode (\code{dev_mode == TRUE}), a
#' "delete" button (red trash icon) is also appended.
#'
#' @param tbl Data frame representing the master table (one row per sample).
#'
#' @return The same data frame with an additional \code{Action} column
#'   containing HTML strings with the rendered button(s) for each row.
#'
#' @details
#' Button IDs follow the convention \code{run_<i>} and \code{delete_<i>}
#' where \code{<i>} is the 1-based row index. These IDs are used by the
#' server-side observer pattern in \code{buildMasterTable.R}.
#'
#' The \code{dev_mode} variable is expected to be present in the global
#' environment (set in \code{TEamo_app.R} via the \code{DEV_MODE}
#' environment variable).
#'
#' @seealso \code{\link{addProgressBar}}
#'
#' @examples
#' \dontrun{
#' master <- addActionButton(master)
#' }
addActionButton <- function(tbl) {
  
  tbl$Action <- vapply(seq_len(nrow(tbl)), function(i) {
    # Always show the play button
    play_button <- as.character(
      actionButton(
        inputId = paste0("run_", i),
        icon    = icon("play"),
        label   = NULL
      )
    )
    
    # Only show delete button in dev mode
    # dev_mode is defined in the global environment (TEamo_app.R)
    delete_button <- if (dev_mode) {
      as.character(
        actionButton(
          inputId = paste0("delete_", i),
          icon    = icon("trash"),
          class = "btn btn-danger"
          , label   = NULL
        )
      )
    } else {
      ""  # Empty string when not in dev mode
    }
    
    download_button <- if (TRUE) {
      as.character(
        actionButton(
          inputId = paste0("download_", i)
          , icon = icon("download")
          , label = NULL
        )
      )
    } else {
      "" # empty string when curation is not finished
    }
    
    paste(play_button, delete_button, download_button)
  }, character(1))
  
  tbl
}