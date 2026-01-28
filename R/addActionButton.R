addActionButton <- function(tbl) {
  # Check if dev mode is enabled (show delete button)
  # Set DEV_MODE environment variable to "true" to enable delete buttons
  dev_mode <- Sys.getenv("DEV_MODE", "false") == "true"
  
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
    
    paste(play_button, delete_button)
  }, character(1))
  
  tbl
}