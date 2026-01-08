addActionButton <- function(tbl) {
  
  tbl$Action <- vapply(seq_len(nrow(tbl)), function(i) {
    
    if (tbl$Status[i] == -1) {
      as.character(
        actionButton(
          inputId = paste0("run_", i),
          icon    = icon("paper-plane"),
          label   = NULL
        )
      )
    } else {
      as.character(
        actionButton(
          inputId = paste0("delete_", i),
          icon    = icon("trash"),
          label   = NULL
        )
      )
    }
    
  }, character(1))
  
  tbl
}
