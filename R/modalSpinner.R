
modalSpinner <- function(
    title = ""
    , text = ""
    , close = TRUE
){
  showModal(modalDialog(
    title = title
    , tags$div(
      style = "text-align: center;",
      icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      tags$p(text)
    )
    , footer = if(close) modalButton("Close") else NULL
    , easyClose = close
  ))
}
