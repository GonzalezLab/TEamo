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
    # dev_mode is defined in the global environment (TEammo_app.R)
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