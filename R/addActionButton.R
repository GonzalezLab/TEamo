addActionButton <- function(tbl) {
  
  tbl$Action <- vapply(seq_len(nrow(tbl)), function(i) {
    paste(
      as.character(
        actionButton(
          inputId = paste0("run_", i),
          icon    = icon("play"),
          label   = NULL
        )
      )
      ,
      as.character(
        actionButton(
          inputId = paste0("delete_", i),
          icon    = icon("trash"),
          class = "btn btn-danger"
          , label   = NULL
        )
      )
    )
  }, character(1))
  
  tbl
}